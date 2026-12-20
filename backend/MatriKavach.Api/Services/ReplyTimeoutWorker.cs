namespace MatriKavach.Api.Services;

public class ReplyTimeoutWorker(IServiceScopeFactory scopes, ILogger<ReplyTimeoutWorker> log) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = scopes.CreateScope();
                await scope.ServiceProvider.GetRequiredService<ReferralService>().ProcessTimeouts();
            }
            catch (Exception e)
            {
                log.LogWarning(e, "Reply timeout sweep failed");
            }
            await Task.Delay(TimeSpan.FromSeconds(1), stoppingToken);
        }
    }
}
