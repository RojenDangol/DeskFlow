using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

// Class (not a positional record) because Dapper maps TINYINT status/priority columns
// to enum properties through setters.
public sealed class TicketDto
{
    public int Id { get; set; }
    public string TicketNumber { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public string? Description { get; set; }
    public TicketStatus Status { get; set; }
    public TicketPriority Priority { get; set; }
    public int? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public string RequesterId { get; set; } = string.Empty;
    public string? RequesterName { get; set; }
    public string? RequesterEmail { get; set; }
    public string? AssigneeId { get; set; }
    public string? AssigneeName { get; set; }
    public DateTime FirstResponseDueAtUtc { get; set; }
    public DateTime? FirstRespondedAtUtc { get; set; }
    public DateTime ResolutionDueAtUtc { get; set; }
    public DateTime? ResolvedAtUtc { get; set; }
    public DateTime? ClosedAtUtc { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? UpdatedAtUtc { get; set; }
    public int TotalPausedMinutes { get; set; }
    public DateTime? PendingStartedAtUtc { get; set; }
    public bool IsFirstResponseOverdue { get; set; }
    public bool IsOverdue { get; set; }
}
