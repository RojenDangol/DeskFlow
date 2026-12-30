using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface INotificationRepository
{
    Task<IReadOnlyList<NotificationDto>> GetForUserAsync(string userId, int take, bool unreadOnly, CancellationToken cancellationToken = default);
    Task<int> GetUnreadCountAsync(string userId, CancellationToken cancellationToken = default);

    /// <summary>
    /// Marks the notification as read for its owner and returns its ticket id
    /// (0 when the notification is not linked to a ticket, null when it does not exist or belongs to someone else).
    /// </summary>
    Task<int?> MarkReadAsync(int id, string userId, CancellationToken cancellationToken = default);

    Task<int> MarkAllReadAsync(string userId, CancellationToken cancellationToken = default);
    Task<int> RunSlaAlertsAsync(int atRiskMinutes, CancellationToken cancellationToken = default);
}
