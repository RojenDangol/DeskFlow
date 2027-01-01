namespace DeskFlow.Application.DTOs;

public sealed class TicketReportRowDto
{
    public int Id { get; set; }
    public string TicketNumber { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public byte Status { get; set; }
    public byte Priority { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string? RequesterName { get; set; }
    public string? RequesterEmail { get; set; }
    public string? AssigneeName { get; set; }
    public string? SlaPolicyName { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? FirstRespondedAtUtc { get; set; }
    public DateTime FirstResponseDueAtUtc { get; set; }
    public DateTime? ResolvedAtUtc { get; set; }
    public DateTime ResolutionDueAtUtc { get; set; }
    public bool FirstResponseMet { get; set; }
    public bool FirstResponseBreached { get; set; }
    public bool ResolutionMet { get; set; }
    public bool ResolutionBreached { get; set; }
    public byte? CsatRating { get; set; }
    public string? CsatComment { get; set; }
}

public sealed record TicketReportFilter(
    DateTime? FromUtc,
    DateTime? ToUtcExclusive,
    byte? Status,
    byte? Priority,
    int? CategoryId,
    string? AssigneeId,
    string? Search);
