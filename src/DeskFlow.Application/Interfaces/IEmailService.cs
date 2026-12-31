using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IEmailService
{
    Task<EmailSettingsDto> GetSettingsAsync(CancellationToken cancellationToken = default);
    Task SaveSettingsAsync(SaveEmailSettingsRequest request, CancellationToken cancellationToken = default);
    Task<EmailPreferencesDto> GetPreferencesAsync(string userId, CancellationToken cancellationToken = default);
    Task SavePreferencesAsync(SaveEmailPreferencesRequest request, CancellationToken cancellationToken = default);

    // Checks global IsEnabled and the recipient's per-event preference before adding to EmailQueue.
    Task<bool> TryQueueForUserAsync(
        string userId,
        string toEmail,
        string? toName,
        EmailEventType eventType,
        string subject,
        string htmlBody,
        CancellationToken cancellationToken = default);

    Task SendTestEmailAsync(string toEmail, CancellationToken cancellationToken = default);
    Task<int> ProcessPendingQueueAsync(int batchSize = 20, CancellationToken cancellationToken = default);
}
