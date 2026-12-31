namespace DeskFlow.Application.DTOs;

// One weekday in the weekly schedule. DayOfWeek: 0 = Sunday ... 6 = Saturday.
// Closed days have no start or end time.
public sealed class BusinessHoursDayDto
{
    public int DayOfWeek { get; set; }
    public bool IsWorkingDay { get; set; }
    public TimeSpan? StartTime { get; set; }
    public TimeSpan? EndTime { get; set; }
}
