using DeskFlow.Application.DTOs;

namespace DeskFlow.Web.Models;

public sealed class SlaDashboardViewModel
{
    public SlaDashboardDto Dashboard { get; init; } = new();
    public BusinessHoursSummaryDto? BusinessHours { get; init; }
    public int? Days { get; init; }

    public string RangeLabel => Days is null ? "All time" : $"Last {Days} days";
}

// Input for the stacked met / breached / waiting bar partial.
public sealed record SlaSplitModel(int Met, int Breached, int Waiting)
{
    public int Total => Met + Breached + Waiting;
}

public static class SlaDisplay
{
    /// <summary>Met as a percentage of decided tickets (met + breached). Null when nothing is decided yet.</summary>
    public static decimal? Compliance(int met, int breached)
    {
        var decided = met + breached;
        return decided == 0 ? null : met * 100m / decided;
    }

    public static string Percent(decimal? value) =>
        value is null ? "—" : $"{Math.Round(value.Value, MidpointRounding.AwayFromZero):0}%";

    // Good at 90% or better, watch from 75%, otherwise danger. Neutral (empty) when nothing is decided yet.
    public static string Tone(decimal? value) => value switch
    {
        null => string.Empty,
        >= 90m => "is-good",
        >= 75m => "is-warn",
        _ => "is-danger"
    };

    public static string Duration(decimal? minutes) =>
        minutes is null ? "—" : FormatMinutes((double)minutes.Value);

    public static string FormatMinutes(double minutes)
    {
        if (minutes < 0)
            minutes = 0;

        var total = (int)Math.Round(minutes, MidpointRounding.AwayFromZero);
        if (total < 1)
            return "< 1m";

        var days = total / 1440;
        var hours = total % 1440 / 60;
        var mins = total % 60;

        if (days > 0)
            return hours > 0 ? $"{days}d {hours}h" : $"{days}d";
        if (hours > 0)
            return mins > 0 ? $"{hours}h {mins}m" : $"{hours}h";
        return $"{mins}m";
    }

    public static string Countdown(DateTime dueUtc, bool overdue, DateTime nowUtc)
    {
        var minutes = (dueUtc - nowUtc).TotalMinutes;
        if (overdue)
            return minutes >= 0 ? "Overdue" : $"Overdue by {FormatMinutes(-minutes)}";

        return minutes <= 0 ? "Due now" : $"Due in {FormatMinutes(minutes)}";
    }

    public static string LateBy(int seconds)
    {
        if (seconds <= 0)
            return "—";

        return seconds < 60 ? "< 1m" : FormatMinutes(Math.Floor(seconds / 60.0));
    }
}
