namespace DeskFlow.Application.DTOs;

// A time zone known to SQL Server's sys.time_zone_info, so it can be used by
// the business-hours calculation. UtcOffset is the current offset, e.g. "+05:45".
public sealed class BusinessTimeZoneDto
{
    public string TimeZoneId { get; set; } = string.Empty;
    public string UtcOffset { get; set; } = string.Empty;
}
