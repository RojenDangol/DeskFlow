namespace DeskFlow.Application.DTOs;

// Single-row business-hours configuration: whether SLA clocks follow the
// calendar and which time zone the weekly schedule and holidays are in.
public sealed class BusinessHoursSettingsDto
{
    public int Id { get; set; } = 1;
    public bool IsEnabled { get; set; }
    public string TimeZoneId { get; set; } = "UTC";
    public DateTime? UpdatedAtUtc { get; set; }
}
