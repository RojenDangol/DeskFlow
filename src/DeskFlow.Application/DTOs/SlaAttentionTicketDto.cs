using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

// An open ticket that is past a target or due within the at-risk window.
// Class (not a positional record) because Dapper maps TINYINT columns through setters.
public sealed class SlaAttentionTicketDto
{
    public int Id { get; set; }
    public string TicketNumber { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public TicketPriority Priority { get; set; }
    public TicketStatus Status { get; set; }
    public string? AssigneeId { get; set; }
    public string? AssigneeName { get; set; }
    public DateTime FirstResponseDueAtUtc { get; set; }
    public DateTime? FirstRespondedAtUtc { get; set; }
    public DateTime ResolutionDueAtUtc { get; set; }
    public bool IsFirstResponseOverdue { get; set; }
    public bool IsResolutionOverdue { get; set; }
    public bool IsFirstResponseDueSoon { get; set; }
    public bool IsResolutionDueSoon { get; set; }

    public bool IsWaitingForFirstResponse => FirstRespondedAtUtc is null;
    public DateTime NextDueAtUtc => IsWaitingForFirstResponse ? FirstResponseDueAtUtc : ResolutionDueAtUtc;
    public bool IsNextOverdue => IsWaitingForFirstResponse ? IsFirstResponseOverdue : IsResolutionOverdue;
}
