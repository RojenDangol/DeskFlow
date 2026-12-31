using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IEmailRepository
{
    Task<EmailSettingsDto> GetSettingsAsync(CancellationToken cancellationToken = default);
    Task SaveSettingsAsync(SaveEmailSettingsRequest request, CancellationToken cancellationToken = default);
    Task<EmailPreferencesDto> GetPreferencesAsync(string userId, CancellationToken cancellationToken = default);
    Task SavePreferencesAsync(SaveEmailPreferencesRequest request, CancellationToken cancellationToken = default);
    Task<int> EnqueueAsync(EnqueueEmailRequest request, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<EmailQueueItemDto>> GetPendingAsync(int batchSize = 20, CancellationToken cancellationToken = default);
    Task MarkSentAsync(int id, CancellationToken cancellationToken = default);
    Task MarkFailedAsync(int id, string errorMessage, CancellationToken cancellationToken = default);
}
