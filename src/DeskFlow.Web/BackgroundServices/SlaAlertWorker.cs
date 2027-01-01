using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Data;
using Microsoft.AspNetCore.Identity;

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
                {
                    logger.LogInformation("SLA alert check created {Count} notification(s).", created);
                    await TryQueueSlaAlertEmailsAsync(scope.ServiceProvider, created, stoppingToken);
                }

                var escalationService = scope.ServiceProvider.GetRequiredService<IEscalationRuleService>();
                var escalations = await escalationService.RunAsync(atRiskMinutes, stoppingToken);
                if (escalations > 0)
                {
                    logger.LogInformation("Escalation rules applied {Count} action(s).", escalations);
                }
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

    private async Task TryQueueSlaAlertEmailsAsync(IServiceProvider services, int alertCount, CancellationToken cancellationToken)
    {
        try
        {
            var emailService = services.GetRequiredService<IEmailService>();
            var userManager = services.GetRequiredService<UserManager<ApplicationUser>>();

            var admins = await userManager.GetUsersInRoleAsync("Administrator");
            var agents = await userManager.GetUsersInRoleAsync("Agent");
            var recipients = admins.Concat(agents)
                .Where(u => !string.IsNullOrWhiteSpace(u.Email))
                .DistinctBy(u => u.Id);

            var subject = alertCount == 1
                ? "DeskFlow SLA alert: 1 new alert"
                : $"DeskFlow SLA alert: {alertCount} new alerts";
            var body = $"""
                <div style="font-family: system-ui, -apple-system, sans-serif; max-width: 560px; margin: 0 auto; padding: 24px; color: #1f2937;">
                    <h2 style="margin: 0 0 12px; color: #111827;">New SLA alerts</h2>
                    <p style="margin: 0 0 12px; line-height: 1.55;">
                        DeskFlow recorded <strong>{alertCount}</strong> new SLA at-risk or breached {(alertCount == 1 ? "alert" : "alerts")}.
                        Sign in to check your notification bell or the SLA dashboard.
                    </p>
                    <p style="margin: 20px 0 0; font-size: 13px; color: #6b7280;">Sent via DeskFlow Helpdesk.</p>
                </div>
                """;

            foreach (var recipient in recipients)
            {
                await emailService.TryQueueForUserAsync(
                    recipient.Id,
                    recipient.Email!,
                    recipient.UserName,
                    EmailEventType.SlaAlert,
                    subject,
                    body,
                    cancellationToken);
            }
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            logger.LogWarning(ex, "Could not queue SLA alert emails.");
        }
    }
}
