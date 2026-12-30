using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class NotificationService(INotificationRepository repository) : INotificationService
{
    public const int MaxTake = 100;
    private const int BellSize = 6;

    public Task<IReadOnlyList<NotificationDto>> GetForUserAsync(string userId, int take, bool unreadOnly, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));

        if (take is < 1 or > MaxTake)
            throw new ArgumentOutOfRangeException(nameof(take), $"Take must be between 1 and {MaxTake}.");

        return repository.GetForUserAsync(userId, take, unreadOnly, cancellationToken);
    }

    public Task<int> GetUnreadCountAsync(string userId, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));

        return repository.GetUnreadCountAsync(userId, cancellationToken);
    }

    public async Task<NotificationBellDto> GetBellAsync(string userId, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));

        var itemsTask = repository.GetForUserAsync(userId, BellSize, unreadOnly: false, cancellationToken);
        var countTask = repository.GetUnreadCountAsync(userId, cancellationToken);
        await Task.WhenAll(itemsTask, countTask);

        return new NotificationBellDto
        {
            UnreadCount = await countTask,
            Items = await itemsTask
        };
    }

    public Task<int?> MarkReadAsync(int id, string userId, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid notification id is required.", nameof(id));

        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));

        return repository.MarkReadAsync(id, userId, cancellationToken);
    }

    public Task<int> MarkAllReadAsync(string userId, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));

        return repository.MarkAllReadAsync(userId, cancellationToken);
    }

    public Task<int> RunSlaAlertsAsync(int atRiskMinutes, CancellationToken cancellationToken = default)
    {
        if (atRiskMinutes is < 1 or > 1440)
            throw new ArgumentOutOfRangeException(nameof(atRiskMinutes), "The at-risk window must be between 1 and 1440 minutes.");

        return repository.RunSlaAlertsAsync(atRiskMinutes, cancellationToken);
    }
}
