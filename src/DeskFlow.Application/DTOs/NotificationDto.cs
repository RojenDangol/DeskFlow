using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

// An in-app notification for one user. TicketNumber / TicketSubject are joined
// from dbo.Tickets for context and are null when the ticket no longer exists.
// Class (not a positional record) because Dapper maps TINYINT columns to enum properties through setters.
public sealed class NotificationDto
{
    public int Id { get; set; }
    public string UserId { get; set; } = string.Empty;
    public int? TicketId { get; set; }
    public string? TicketNumber { get; set; }
    public string? TicketSubject { get; set; }
    public NotificationType Type { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Message { get; set; } = string.Empty;
    public SlaTarget? Target { get; set; }
    public bool IsRead { get; set; }
    public DateTime? ReadAtUtc { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}
