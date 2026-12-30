using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

// Class (not a positional record) because Dapper maps TINYINT priority columns
// to enum properties through setters.
public sealed class SlaPriorityBreakdownDto
{
    public TicketPriority Priority { get; set; }
    public int Total { get; set; }
    public int OpenTickets { get; set; }
    public int FirstResponseMet { get; set; }
    public int FirstResponseBreached { get; set; }
    public int ResolutionMet { get; set; }
    public int ResolutionBreached { get; set; }

    public int FirstResponseWaiting => Math.Max(0, Total - FirstResponseMet - FirstResponseBreached);
    public int ResolutionWaiting => Math.Max(0, Total - ResolutionMet - ResolutionBreached);
}
