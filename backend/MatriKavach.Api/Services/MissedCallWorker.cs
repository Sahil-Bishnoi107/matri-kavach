namespace MatriKavach.Api.Services;

public class MissedCallWorker(IServiceScopeFactory scopes, ILogger<MissedCallWorker> log) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = scopes.CreateScope();
                await scope.ServiceProvider.GetRequiredService<CallService>().MarkMissedCalls();
            }
            catch (Exception e)
            {
                log.LogError(e, "Missed call check failed");
            }
            await Task.Delay(TimeSpan.FromSeconds(5), stoppingToken);
        }
    }
}
