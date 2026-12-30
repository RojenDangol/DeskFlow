namespace DeskFlow.Application.DTOs;

// Class (not a record) because Dapper maps the stored procedure's summary row through setters.
public sealed class SlaDashboardSummaryDto
{
    public int TotalTickets { get; set; }
    public int OpenTickets { get; set; }
    public int ResolvedTickets { get; set; }
    public int FirstResponseMet { get; set; }
    public int FirstResponseBreached { get; set; }
    public int ResolutionMet { get; set; }
    public int ResolutionBreached { get; set; }
    public int OpenResolutionBreaches { get; set; }
    public int OpenResponseBreaches { get; set; }
    public int OpenBreachedTickets { get; set; }
    public int DueSoonTickets { get; set; }
    public decimal? AvgResolutionMinutes { get; set; }
    public decimal? AvgFirstResponseMinutes { get; set; }

    public int FirstResponseWaiting => Math.Max(0, TotalTickets - FirstResponseMet - FirstResponseBreached);
    public int ResolutionWaiting => Math.Max(0, TotalTickets - ResolutionMet - ResolutionBreached);
}
