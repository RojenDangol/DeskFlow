using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface INotificationService
{
    Task<IReadOnlyList<NotificationDto>> GetForUserAsync(string userId, int take, bool unreadOnly, CancellationToken cancellationToken = default);
    Task<int> GetUnreadCountAsync(string userId, CancellationToken cancellationToken = default);
    Task<NotificationBellDto> GetBellAsync(string userId, CancellationToken cancellationToken = default);

    /// <summary>
    /// Marks a notification as read and returns its ticket id (0 = no linked ticket, null = not found / not owned).
    /// </summary>
    Task<int?> MarkReadAsync(int id, string userId, CancellationToken cancellationToken = default);

    Task<int> MarkAllReadAsync(string userId, CancellationToken cancellationToken = default);
    Task<int> RunSlaAlertsAsync(int atRiskMinutes, CancellationToken cancellationToken = default);
}
