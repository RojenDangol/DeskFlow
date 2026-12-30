using DeskFlow.Application.Interfaces;

namespace DeskFlow.Web.BackgroundServices;

// Runs the SLA alert stored procedure on a schedule so at-risk and breached
// targets show up in the notification centre even when nobody is on the dashboard.
// The procedure dedupes alerts, so running it repeatedly (or on every start) is safe.
public sealed class SlaAlertWorker(
    IServiceScopeFactory scopeFactory,
    IConfiguration configuration,
    ILogger<SlaAlertWorker> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var intervalSeconds = Math.Max(15, configuration.GetValue("SlaAlerts:IntervalSeconds", 60));
        var atRiskMinutes = Math.Clamp(configuration.GetValue("SlaAlerts:AtRiskMinutes", 60), 1, 1440);
        var interval = TimeSpan.FromSeconds(intervalSeconds);

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = scopeFactory.CreateScope();
                var notificationService = scope.ServiceProvider.GetRequiredService<INotificationService>();
                var created = await notificationService.RunSlaAlertsAsync(atRiskMinutes, stoppingToken);
                if (created > 0)
                    logger.LogInformation("SLA alert check created {Count} notification(s).", created);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                // Never take the host down: log and try again on the next tick.
                logger.LogError(ex, "SLA alert check failed; retrying in {Interval}.", interval);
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
