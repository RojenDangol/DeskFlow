namespace DeskFlow.Application.DTOs;

// Data rendered by the navbar bell: the unread badge plus the latest few notifications.
public sealed class NotificationBellDto
{
    public int UnreadCount { get; init; }
    public IReadOnlyList<NotificationDto> Items { get; init; } = Array.Empty<NotificationDto>();
}
