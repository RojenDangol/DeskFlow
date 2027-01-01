using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

public sealed class TicketAuditEventDto
{
    public int Id { get; set; }
    public int TicketId { get; set; }
    public string? ActorId { get; set; }
    public string? ActorName { get; set; }
    public string? ActorEmail { get; set; }
    public TicketAuditEventType EventType { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Details { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}

public sealed record CreateTicketAuditEventRequest(
    int TicketId,
    string? ActorId,
    TicketAuditEventType EventType,
    string Title,
    string? Details);
