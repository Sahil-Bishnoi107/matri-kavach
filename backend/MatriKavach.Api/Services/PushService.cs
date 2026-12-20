using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;
using MatriKavach.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

// sends data-only, high-priority pushes so a closed or locked phone wakes up and shows the call screen
public class PushService
{
    private readonly FirebaseMessaging? _fcm;
    private readonly IServiceScopeFactory _scopes;
    private readonly ILogger<PushService> _log;

    public PushService(IConfiguration config, IServiceScopeFactory scopes, ILogger<PushService> log)
    {
        _scopes = scopes;
        _log = log;
        // servers: the whole JSON in Firebase:ServiceAccountJson (env var Firebase__ServiceAccountJson); local: a file path
        string json = config["Firebase:ServiceAccountJson"] ?? "";
        string path = config["Firebase:ServiceAccountPath"] ?? "";
        // a bad credential must not take the calls API down with it: log it and carry on without push
        try
        {
            GoogleCredential credential;
            if (!string.IsNullOrWhiteSpace(json))
                credential = CredentialFactory.FromJson<ServiceAccountCredential>(json).ToGoogleCredential();
            else if (File.Exists(path))
                credential = CredentialFactory.FromFile<ServiceAccountCredential>(path).ToGoogleCredential();
            else
            {
                _log.LogWarning("No Firebase service account (Firebase:ServiceAccountJson or Firebase:ServiceAccountPath), push is off: only phones with the app open can be rung");
                return;
            }
            var app = FirebaseApp.DefaultInstance ?? FirebaseApp.Create(new AppOptions { Credential = credential });
            _fcm = FirebaseMessaging.GetMessaging(app);
            _log.LogInformation("Firebase push is on");
        }
        catch (Exception e)
        {
            _log.LogError(e, "Firebase service account could not be read, push is off");
        }
    }

    public bool Enabled => _fcm != null;

    public async Task SendData(string party, Dictionary<string, string> data, TimeSpan ttl)
    {
        if (_fcm == null) return;
        try
        {
            using var scope = _scopes.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var tokens = await db.DeviceTokens.Where(d => d.Party == party).ToListAsync();
            if (tokens.Count == 0) return;

            var res = await _fcm.SendEachForMulticastAsync(new MulticastMessage
            {
                Tokens = tokens.Select(t => t.Token).ToList(),
                Data = data,
                Android = new AndroidConfig { Priority = Priority.High, TimeToLive = ttl },
            });
            _log.LogInformation("Push {Type} to {Party}: {Ok} sent, {Failed} failed", data.GetValueOrDefault("type"), party, res.SuccessCount, res.FailureCount);

            // drop tokens of uninstalled apps
            for (int i = 0; i < res.Responses.Count; i++)
            {
                var code = res.Responses[i].Exception?.MessagingErrorCode;
                if (code == MessagingErrorCode.Unregistered || code == MessagingErrorCode.InvalidArgument) db.DeviceTokens.Remove(tokens[i]);
            }
            await db.SaveChangesAsync();
        }
        catch (Exception e)
        {
            _log.LogError(e, "Push to {Party} failed", party);
        }
    }
}
