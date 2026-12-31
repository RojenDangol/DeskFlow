namespace DeskFlow.Application.DTOs;

// Compact description of the business-hours calendar for dashboards and
// policy pages: whether it is active, the weekly pattern and the current
// open/closed state in the configured time zone.
public sealed class BusinessHoursSummaryDto
{
    public bool IsEnabled { get; set; }
    public bool IsOpenNow { get; set; }
    public string TimeZoneId { get; set; } = "UTC";
    public string TimeZoneLabel { get; set; } = "UTC (UTC+00:00)";
    public string ScheduleText { get; set; } = string.Empty;
    // Full status line, e.g. "Open now · closes 17:00" or "Closed · opens tomorrow 09:00".
    public string StatusText { get; set; } = string.Empty;
    // The part after the state: "Closes at 17:00", "Opens tomorrow at 09:00", "Running around the clock".
    public string StatusDetail { get; set; } = string.Empty;
    public string LocalTimeText { get; set; } = string.Empty;
    public int HolidayCount { get; set; }
}
