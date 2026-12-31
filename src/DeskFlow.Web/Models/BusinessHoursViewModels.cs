using System.Globalization;
using DeskFlow.Application.DTOs;

namespace DeskFlow.Web.Models;

// Form input for the schedule settings card.
public sealed class BusinessHoursSettingsInput
{
    public bool IsEnabled { get; set; }
    public string TimeZoneId { get; set; } = "UTC";
}

// Form input for one weekday row. StartTime / EndTime arrive as "HH:mm" from
// <input type="time"> and stay as text so invalid entries can be reported.
public sealed class BusinessHoursDayInput
{
    public int DayOfWeek { get; set; }
    public bool IsWorkingDay { get; set; }
    public string? StartTime { get; set; }
    public string? EndTime { get; set; }

    public TimeSpan? Start => Parse(StartTime);
    public TimeSpan? End => Parse(EndTime);

    public int? Minutes
    {
        get
        {
            var start = Start;
            var end = End;
            return start is not null && end is not null && end > start
                ? (int)(end.Value - start.Value).TotalMinutes
                : null;
        }
    }

    public static string? Format(TimeSpan? value) =>
        value is null ? null : value.Value.ToString(@"hh\:mm", CultureInfo.InvariantCulture);

    private static TimeSpan? Parse(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;

        if (TimeSpan.TryParseExact(value, @"hh\:mm", CultureInfo.InvariantCulture, out var time) && time >= TimeSpan.Zero && time < TimeSpan.FromDays(1))
            return time;

        if (TimeSpan.TryParseExact(value, @"hh\:mm\:ss", CultureInfo.InvariantCulture, out time) && time >= TimeSpan.Zero && time < TimeSpan.FromDays(1))
            return time;

        return null;
    }
}

// Form input for the add-holiday row. HolidayDate is the yyyy-MM-dd text of
// <input type="date">, parsed in the controller to avoid culture surprises.
public sealed class BusinessHolidayInput
{
    public string? Name { get; set; }
    public string? HolidayDate { get; set; }
}

public sealed class BusinessHoursViewModel
{
    public BusinessHoursSettingsInput Settings { get; set; } = new();
    // Always 7 entries indexed by DayOfWeek (0 = Sunday .. 6 = Saturday).
    public List<BusinessHoursDayInput> Days { get; set; } = [];
    public BusinessHolidayInput Holiday { get; set; } = new();

    public IReadOnlyList<BusinessHolidayDto> Holidays { get; set; } = [];
    public IReadOnlyList<BusinessTimeZoneDto> TimeZones { get; set; } = [];
    public BusinessHoursSummaryDto Summary { get; set; } = new();

    public string? SettingsError { get; set; }
    public string? ScheduleError { get; set; }
    public string? HolidayError { get; set; }

    // Monday-first order used for display while DayOfWeek stays 0 = Sunday.
    public static readonly int[] DisplayOrder = [1, 2, 3, 4, 5, 6, 0];

    public int WorkingDayCount => Days.Count(d => d.IsWorkingDay);
    public int WeeklyMinutes => Days.Where(d => d.IsWorkingDay).Sum(d => d.Minutes ?? 0);

    public string WeeklyTotalText
    {
        get
        {
            if (WorkingDayCount == 0)
                return "No working days selected";

            var hours = WeeklyMinutes / 60;
            var mins = WeeklyMinutes % 60;
            var span = mins == 0 ? $"{hours}h" : $"{hours}h {mins}m";
            return $"{span} per week across {WorkingDayCount} {(WorkingDayCount == 1 ? "working day" : "working days")}";
        }
    }

    public static string FormatDuration(int minutes)
    {
        if (minutes <= 0)
            return "0h";

        var hours = minutes / 60;
        var mins = minutes % 60;
        if (hours == 0)
            return $"{mins}m";
        return mins == 0 ? $"{hours}h" : $"{hours}h {mins}m";
    }

    public static string DayName(int dayOfWeek) => dayOfWeek switch
    {
        0 => "Sunday",
        1 => "Monday",
        2 => "Tuesday",
        3 => "Wednesday",
        4 => "Thursday",
        5 => "Friday",
        _ => "Saturday"
    };

    public static string DayShort(int dayOfWeek) => dayOfWeek switch
    {
        0 => "Sun",
        1 => "Mon",
        2 => "Tue",
        3 => "Wed",
        4 => "Thu",
        5 => "Fri",
        _ => "Sat"
    };
}
