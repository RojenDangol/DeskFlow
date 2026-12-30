using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

// One breached target. ActualAtUtc is null when the target has not been met yet
// (still overdue, or resolved without a public reply for a first-response breach).
// Class (not a positional record) because Dapper maps TINYINT columns through setters.
public sealed class SlaBreachDto
{
    public int TicketId { get; set; }
    public string TicketNumber { get; set; } = string.Empty;
    public string Subject { get; set; } = string.Empty;
    public TicketPriority Priority { get; set; }
    public SlaTarget Target { get; set; }
    public DateTime DueAtUtc { get; set; }
    public DateTime? ActualAtUtc { get; set; }
    public bool IsTicketResolved { get; set; }
    public int SecondsLate { get; set; }
}
