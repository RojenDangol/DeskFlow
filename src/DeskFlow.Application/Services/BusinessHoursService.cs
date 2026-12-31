using System.Globalization;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class BusinessHoursService(IBusinessHoursRepository repository) : IBusinessHoursService
{
    private const int MaxHolidayNameLength = 120;

    // 0 = Sunday ... 6 = Saturday, matching SQL Server's DATEPART-independent numbering.
    private static readonly string[] DayAbbreviations = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    private static readonly string[] DayFullNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

    // Weeks are shown and summarised Monday first.
    private static readonly int[] DisplayOrder = [1, 2, 3, 4, 5, 6, 0];

    public Task<BusinessHoursSettingsDto> GetSettingsAsync(CancellationToken cancellationToken = default)
        => repository.GetSettingsAsync(cancellationToken);

    public Task<IReadOnlyList<BusinessHoursDayDto>> GetWeekAsync(CancellationToken cancellationToken = default)
        => repository.GetWeekAsync(cancellationToken);

    public Task<IReadOnlyList<BusinessHolidayDto>> GetHolidaysAsync(CancellationToken cancellationToken = default)
        => repository.GetHolidaysAsync(cancellationToken);

    public Task<IReadOnlyList<BusinessTimeZoneDto>> GetTimeZonesAsync(CancellationToken cancellationToken = default)
        => repository.GetTimeZonesAsync(cancellationToken);

    public async Task SaveSettingsAsync(SaveBusinessHoursSettingsRequest request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.TimeZoneId))
            throw new ArgumentException("A time zone is required.", nameof(request));

        var timeZoneId = request.TimeZoneId.Trim();
        if (timeZoneId.Length > 100)
            throw new ArgumentException("Time zone cannot exceed 100 characters.", nameof(request));

        await repository.SaveSettingsAsync(new SaveBusinessHoursSettingsRequest(request.IsEnabled, timeZoneId), cancellationToken);
    }

    public async Task SaveWeekAsync(IReadOnlyList<BusinessHoursDayDto> days, CancellationToken cancellationToken = default)
    {
        if (days is null || days.Count != 7)
            throw new ArgumentException("A schedule for all seven days is required.", nameof(days));

        var normalized = new List<BusinessHoursDayDto>(7);
        var seen = new HashSet<int>();

        foreach (var day in days)
        {
            if (day.DayOfWeek is < 0 or > 6 || !seen.Add(day.DayOfWeek))
                throw new ArgumentException("Each day of the week must appear exactly once.", nameof(days));

            var name = DayFullNames[day.DayOfWeek];

            if (!day.IsWorkingDay)
            {
                normalized.Add(new BusinessHoursDayDto { DayOfWeek = day.DayOfWeek, IsWorkingDay = false });
                continue;
            }

            if (day.StartTime is null || day.EndTime is null)
                throw new ArgumentException($"{name} needs both a start and an end time.", nameof(days));

            var start = TruncateToMinutes(day.StartTime.Value, name);
            var end = TruncateToMinutes(day.EndTime.Value, name);

            if (start >= end)
                throw new ArgumentException($"{name}: the end time must be after the start time.", nameof(days));

            normalized.Add(new BusinessHoursDayDto
            {
                DayOfWeek = day.DayOfWeek,
                IsWorkingDay = true,
                StartTime = start,
                EndTime = end
            });
        }

        await repository.SaveWeekAsync(normalized, cancellationToken);
    }

    public async Task<int> AddHolidayAsync(CreateBusinessHolidayRequest request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.Name))
            throw new ArgumentException("Holiday name is required.", nameof(request));

        var name = request.Name.Trim();
        if (name.Length > MaxHolidayNameLength)
            throw new ArgumentException($"Holiday name cannot exceed {MaxHolidayNameLength} characters.", nameof(request));

        if (request.HolidayDate == default)
            throw new ArgumentException("A holiday date is required.", nameof(request));

        var date = request.HolidayDate.Date;
        if (date.Year is < 2000 or > 2100)
            throw new ArgumentException("Holiday date must be between 2000 and 2100.", nameof(request));

        return await repository.AddHolidayAsync(new CreateBusinessHolidayRequest(name, date), cancellationToken);
    }

    public async Task<bool> DeleteHolidayAsync(int id, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid holiday id is required.", nameof(id));

        return await repository.DeleteHolidayAsync(id, cancellationToken);
    }

    public Task<int> RecalculateOpenTicketsAsync(CancellationToken cancellationToken = default)
        => repository.RecalculateOpenTicketsAsync(cancellationToken);

    public async Task<BusinessHoursSummaryDto> GetSummaryAsync(CancellationToken cancellationToken = default)
    {
        var settingsTask = repository.GetSettingsAsync(cancellationToken);
        var weekTask = repository.GetWeekAsync(cancellationToken);
        var holidaysTask = repository.GetHolidaysAsync(cancellationToken);
        var zonesTask = repository.GetTimeZonesAsync(cancellationToken);
        await Task.WhenAll(settingsTask, weekTask, holidaysTask, zonesTask);

        var settings = await settingsTask;
        var week = await weekTask;
        var holidays = await holidaysTask;
        var zones = await zonesTask;

        var zone = zones.FirstOrDefault(z => string.Equals(z.TimeZoneId, settings.TimeZoneId, StringComparison.OrdinalIgnoreCase));
        var zoneLabel = zone is null ? settings.TimeZoneId : $"{zone.TimeZoneId} (UTC{zone.UtcOffset})";

        var localNow = LocalNow(settings.TimeZoneId);
        var summary = new BusinessHoursSummaryDto
        {
            IsEnabled = settings.IsEnabled,
            TimeZoneId = settings.TimeZoneId,
            TimeZoneLabel = zoneLabel,
            ScheduleText = BuildScheduleText(week),
            HolidayCount = holidays.Count,
            LocalTimeText = localNow.ToString("ddd d MMM, HH:mm", CultureInfo.InvariantCulture)
        };

        if (!settings.IsEnabled)
        {
            summary.StatusText = "24/7 schedule";
            summary.StatusDetail = "Running around the clock";
            return summary;
        }

        var windows = week
            .Where(d => d.IsWorkingDay && d.StartTime is not null && d.EndTime is not null && d.StartTime < d.EndTime)
            .GroupBy(d => d.DayOfWeek)
            .ToDictionary(g => g.Key, g => (Start: g.First().StartTime!.Value, End: g.First().EndTime!.Value));

        if (windows.Count == 0)
        {
            summary.StatusText = "No working hours configured";
            summary.StatusDetail = "Add at least one working day";
            return summary;
        }

        var holidayDates = holidays.Select(h => DateOnly.FromDateTime(h.HolidayDate)).ToHashSet();
        var localDate = DateOnly.FromDateTime(localNow);
        var localTime = localNow.TimeOfDay;

        bool TryGetWindow(DateOnly date, out TimeSpan start, out TimeSpan end)
        {
            start = default;
            end = default;
            return !holidayDates.Contains(date)
                && windows.TryGetValue((int)date.DayOfWeek, out var window)
                && (start = window.Start) >= TimeSpan.Zero
                && (end = window.End) > start;
        }

        if (TryGetWindow(localDate, out var todayStart, out var todayEnd))
        {
            if (localTime >= todayStart && localTime < todayEnd)
            {
                summary.IsOpenNow = true;
                summary.StatusDetail = $"Closes at {FormatTime(todayEnd)}";
                summary.StatusText = $"Open now · closes {FormatTime(todayEnd)}";
                return summary;
            }

            if (localTime < todayStart)
            {
                summary.StatusDetail = $"Opens today at {FormatTime(todayStart)}";
                summary.StatusText = $"Closed · opens today {FormatTime(todayStart)}";
                return summary;
            }
        }

        for (var offset = 1; offset <= 370; offset++)
        {
            var date = localDate.AddDays(offset);
            if (!TryGetWindow(date, out var nextStart, out _))
                continue;

            var dayLabel = offset == 1 ? "tomorrow" : date.ToString("ddd", CultureInfo.InvariantCulture);
            summary.StatusDetail = $"Opens {dayLabel} at {FormatTime(nextStart)}";
            summary.StatusText = $"Closed · opens {dayLabel} {FormatTime(nextStart)}";
            return summary;
        }

        summary.StatusDetail = "No upcoming working day";
        summary.StatusText = "Closed · no upcoming working day";
        return summary;
    }

    private static DateTime LocalNow(string timeZoneId)
    {
        try
        {
            var zone = TimeZoneInfo.FindSystemTimeZoneById(timeZoneId);
            return TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, zone);
        }
        catch (Exception ex) when (ex is TimeZoneNotFoundException or InvalidTimeZoneException)
        {
            return DateTime.UtcNow;
        }
    }

    private static TimeSpan TruncateToMinutes(TimeSpan value, string dayName)
    {
        if (value < TimeSpan.Zero || value >= TimeSpan.FromDays(1))
            throw new ArgumentException($"{dayName}: times must be between 00:00 and 23:59.", nameof(value));

        return new TimeSpan(value.Hours, value.Minutes, 0);
    }

    private static string FormatTime(TimeSpan time) => time.ToString(@"hh\:mm", CultureInfo.InvariantCulture);

    private static string BuildScheduleText(IReadOnlyList<BusinessHoursDayDto> week)
    {
        var byDay = week
            .GroupBy(d => d.DayOfWeek)
            .ToDictionary(g => g.Key, g => g.First());

        var segments = new List<string>();
        int? runStartDay = null;
        int? runEndDay = null;
        TimeSpan runStart = default;
        TimeSpan runEnd = default;

        void FlushRun()
        {
            if (runStartDay is null || runEndDay is null)
                return;

            var dayLabel = runStartDay == runEndDay
                ? DayAbbreviations[runStartDay.Value]
                : $"{DayAbbreviations[runStartDay.Value]}–{DayAbbreviations[runEndDay.Value]}";

            segments.Add($"{dayLabel} {FormatTime(runStart)}–{FormatTime(runEnd)}");
            runStartDay = null;
            runEndDay = null;
        }

        foreach (var dayOfWeek in DisplayOrder)
        {
            if (!byDay.TryGetValue(dayOfWeek, out var day)
                || !day.IsWorkingDay
                || day.StartTime is null
                || day.EndTime is null
                || day.StartTime >= day.EndTime)
            {
                FlushRun();
                continue;
            }

            var start = day.StartTime.Value;
            var end = day.EndTime.Value;

            if (runStartDay is not null && runStart == start && runEnd == end)
            {
                runEndDay = dayOfWeek;
            }
            else
            {
                FlushRun();
                runStartDay = dayOfWeek;
                runEndDay = dayOfWeek;
                runStart = start;
                runEnd = end;
            }
        }

        FlushRun();

        return segments.Count == 0 ? "No working hours configured" : string.Join(", ", segments);
    }
}
