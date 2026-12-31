using System.Globalization;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator")]
public sealed class BusinessHoursController(IBusinessHoursService businessHoursService) : Controller
{
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var model = await BuildViewModelAsync(null, null, null, cancellationToken);
        return View(model);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SaveSettings(BusinessHoursSettingsInput input, CancellationToken cancellationToken)
    {
        try
        {
            await businessHoursService.SaveSettingsAsync(
                new SaveBusinessHoursSettingsRequest(input.IsEnabled, input.TimeZoneId ?? string.Empty),
                cancellationToken);

            TempData["Success"] = input.IsEnabled
                ? "Business hours saved. New tickets now count SLA time only during working hours."
                : "Business hours saved. SLA clocks now run around the clock.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            var model = await BuildViewModelAsync(input, null, null, cancellationToken);
            model.SettingsError = ex.Message;
            return View(nameof(Index), model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SaveWeek(List<BusinessHoursDayInput>? days, CancellationToken cancellationToken)
    {
        var posted = days ?? [];
        try
        {
            if (posted.Count != 7
                || posted.Any(d => d.DayOfWeek is < 0 or > 6)
                || posted.Select(d => d.DayOfWeek).Distinct().Count() != 7)
            {
                throw new ArgumentException("The weekly schedule was incomplete. Please review the days and save again.");
            }

            var normalized = new List<BusinessHoursDayDto>(7);
            foreach (var day in posted.OrderBy(d => d.DayOfWeek))
            {
                var dayName = BusinessHoursViewModel.DayName(day.DayOfWeek);

                if (!day.IsWorkingDay)
                {
                    normalized.Add(new BusinessHoursDayDto { DayOfWeek = day.DayOfWeek, IsWorkingDay = false });
                    continue;
                }

                normalized.Add(new BusinessHoursDayDto
                {
                    DayOfWeek = day.DayOfWeek,
                    IsWorkingDay = true,
                    StartTime = ParseTime(day.StartTime, dayName, "start"),
                    EndTime = ParseTime(day.EndTime, dayName, "end")
                });
            }

            await businessHoursService.SaveWeekAsync(normalized, cancellationToken);
            TempData["Success"] = "Weekly schedule saved.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            var model = await BuildViewModelAsync(null, posted, null, cancellationToken);
            model.ScheduleError = ex.Message;
            return View(nameof(Index), model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddHoliday(BusinessHolidayInput input, CancellationToken cancellationToken)
    {
        try
        {
            if (!DateOnly.TryParseExact(input.HolidayDate?.Trim(), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var date))
                throw new ArgumentException("Pick a holiday date.");

            await businessHoursService.AddHolidayAsync(
                new CreateBusinessHolidayRequest(input.Name ?? string.Empty, date.ToDateTime(TimeOnly.MinValue)),
                cancellationToken);

            TempData["Success"] = $"Holiday added for {date.ToString("d MMM yyyy", CultureInfo.InvariantCulture)}.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            var model = await BuildViewModelAsync(null, null, input, cancellationToken);
            model.HolidayError = ex.Message;
            return View(nameof(Index), model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> DeleteHoliday(int id, CancellationToken cancellationToken)
    {
        var deleted = await businessHoursService.DeleteHolidayAsync(id, cancellationToken);
        if (deleted)
            TempData["Success"] = "Holiday removed.";
        else
            TempData["Error"] = "That holiday no longer exists.";

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Recalculate(CancellationToken cancellationToken)
    {
        var updated = await businessHoursService.RecalculateOpenTicketsAsync(cancellationToken);
        TempData["Success"] = updated == 0
            ? "Open ticket deadlines are already up to date."
            : $"Recalculated deadlines for {updated} open {(updated == 1 ? "ticket" : "tickets")}.";

        return RedirectToAction(nameof(Index));
    }

    private static TimeSpan? ParseTime(string? value, string dayName, string label)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;

        var text = value.Trim();
        if (TimeSpan.TryParseExact(text, @"hh\:mm", CultureInfo.InvariantCulture, out var time)
            || TimeSpan.TryParseExact(text, @"hh\:mm\:ss", CultureInfo.InvariantCulture, out time))
        {
            return time;
        }

        throw new ArgumentException($"{dayName}: enter the {label} time as HH:mm (24-hour).");
    }

    private async Task<BusinessHoursViewModel> BuildViewModelAsync(
        BusinessHoursSettingsInput? postedSettings,
        IReadOnlyList<BusinessHoursDayInput>? postedDays,
        BusinessHolidayInput? postedHoliday,
        CancellationToken cancellationToken)
    {
        var settingsTask = businessHoursService.GetSettingsAsync(cancellationToken);
        var weekTask = businessHoursService.GetWeekAsync(cancellationToken);
        var holidaysTask = businessHoursService.GetHolidaysAsync(cancellationToken);
        var zonesTask = businessHoursService.GetTimeZonesAsync(cancellationToken);
        var summaryTask = businessHoursService.GetSummaryAsync(cancellationToken);
        await Task.WhenAll(settingsTask, weekTask, holidaysTask, zonesTask, summaryTask);

        var settings = await settingsTask;
        var week = await weekTask;
        var holidays = await holidaysTask;
        var zones = await zonesTask;
        var summary = await summaryTask;

        var days = new List<BusinessHoursDayInput>(7);
        for (var dayOfWeek = 0; dayOfWeek < 7; dayOfWeek++)
        {
            var saved = week.FirstOrDefault(d => d.DayOfWeek == dayOfWeek);
            days.Add(new BusinessHoursDayInput
            {
                DayOfWeek = dayOfWeek,
                IsWorkingDay = saved?.IsWorkingDay ?? false,
                StartTime = BusinessHoursDayInput.Format(saved?.StartTime),
                EndTime = BusinessHoursDayInput.Format(saved?.EndTime)
            });
        }

        if (postedDays is not null)
        {
            foreach (var posted in postedDays)
            {
                if (posted.DayOfWeek is < 0 or > 6)
                    continue;

                days[posted.DayOfWeek] = new BusinessHoursDayInput
                {
                    DayOfWeek = posted.DayOfWeek,
                    IsWorkingDay = posted.IsWorkingDay,
                    StartTime = posted.StartTime,
                    EndTime = posted.EndTime
                };
            }
        }

        return new BusinessHoursViewModel
        {
            Settings = postedSettings is null
                ? new BusinessHoursSettingsInput { IsEnabled = settings.IsEnabled, TimeZoneId = settings.TimeZoneId }
                : new BusinessHoursSettingsInput { IsEnabled = postedSettings.IsEnabled, TimeZoneId = postedSettings.TimeZoneId ?? settings.TimeZoneId },
            Days = days,
            Holiday = postedHoliday ?? new BusinessHolidayInput(),
            Holidays = holidays,
            TimeZones = zones,
            Summary = summary
        };
    }
}
