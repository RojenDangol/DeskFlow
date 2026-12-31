using DeskFlow.Application.Interfaces;

namespace DeskFlow.Web.BackgroundServices;

// Polls dbo.EmailQueue on a schedule and dispatches pending/retryable emails via SMTP.
// If global email sending is disabled in dbo.EmailSettings, each tick is a quick no-op.
public sealed class EmailDispatchWorker(
    IServiceScopeFactory scopeFactory,
    IConfiguration configuration,
    ILogger<EmailDispatchWorker> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var intervalSeconds = Math.Max(10, configuration.GetValue("EmailDispatch:IntervalSeconds", 30));
        var batchSize = Math.Clamp(configuration.GetValue("EmailDispatch:BatchSize", 20), 1, 100);
        var interval = TimeSpan.FromSeconds(intervalSeconds);

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = scopeFactory.CreateScope();
                var emailService = scope.ServiceProvider.GetRequiredService<IEmailService>();
                var sent = await emailService.ProcessPendingQueueAsync(batchSize, stoppingToken);
                if (sent > 0)
                    logger.LogInformation("Email dispatch worker sent {Count} queued email(s).", sent);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                // Never take the host down: log and try again on the next tick.
                logger.LogError(ex, "Email dispatch cycle failed; retrying in {Interval}.", interval);
            }

            try
            {
                await Task.Delay(interval, stoppingToken);
            }
            catch (OperationCanceledException)
            {
                break;
            }
        }
    }
}
