using System.Text.RegularExpressions;
using MatriKavach.Api.Services.Agora;

namespace MatriKavach.Api.Services;

public class AgoraTokenService
{
    private static readonly Regex HexId = new("^[0-9a-fA-F]{32}$");
    private readonly IConfiguration _config;

    public AgoraTokenService(IConfiguration config, ILogger<AgoraTokenService> log)
    {
        _config = config;
        // a wrong App ID only shows up on the phone as "could not connect", so flag it at startup
        if (AppId.Length == 0)
            log.LogWarning("Agora:AppId is not set. Calls will not connect. Set it with: dotnet user-secrets set \"Agora:AppId\" \"<32 hex characters>\"");
        else if (!HexId.IsMatch(AppId))
            log.LogWarning("Agora:AppId does not look like an Agora App ID (expected 32 hex characters, got {Length}). Calls will fail to connect.", AppId.Length);
        string cert = config["Agora:AppCertificate"] ?? "";
        if (cert.Length > 0 && !HexId.IsMatch(cert))
            log.LogWarning("Agora:AppCertificate does not look like an Agora certificate (expected 32 hex characters, got {Length}).", cert.Length);
    }

    public string AppId => (_config["Agora:AppId"] ?? "").Trim();

    // null when no certificate is set (Agora project in "testing mode", App ID only)
    public string? BuildRtcToken(string channel, int uid)
    {
        string cert = (_config["Agora:AppCertificate"] ?? "").Trim();
        if (string.IsNullOrWhiteSpace(cert)) return null;
        return AgoraRtcToken.Build(AppId, cert, channel, (uint)uid, 3600);
    }
}
