using System.Globalization;
using DeskFlow.Application.DTOs;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Web.Models;

public static class NotificationFilters
{
    public const string All = "all";
    public const string Unread = "unread";

    public static string Normalize(string? value) =>
        string.Equals(value, Unread, StringComparison.OrdinalIgnoreCase) ? Unread : All;
}

public sealed class NotificationsViewModel
{
    public string Filter { get; init; } = NotificationFilters.All;
    public int UnreadCount { get; init; }
    public int Take { get; init; } = 50;
    public bool HasMore { get; init; }
    public IReadOnlyList<NotificationDto> Items { get; init; } = Array.Empty<NotificationDto>();
    public DateTime NowUtc { get; init; } = DateTime.UtcNow;

    public bool IsUnreadOnly => Filter == NotificationFilters.Unread;
}

// Presentation helpers shared by the navbar bell and the notification centre.
public static class NotificationDisplay
{
    // CSS tone class for the icon tile of each notification type.
    public static string Tone(NotificationType type) => type switch
    {
        NotificationType.TicketCreated => "is-info",
        NotificationType.TicketAssigned => "is-primary",
        NotificationType.TicketReplied => "is-primary",
        NotificationType.TicketStatusChanged => "is-success",
        NotificationType.SlaAtRisk => "is-warn",
        _ => "is-danger"
    };

    public static string Kind(NotificationType type) => type switch
    {
        NotificationType.TicketCreated => "New ticket",
        NotificationType.TicketAssigned => "Assigned",
        NotificationType.TicketReplied => "Reply",
        NotificationType.TicketStatusChanged => "Status",
        NotificationType.SlaAtRisk => "SLA at risk",
        _ => "SLA breached"
    };

    public static string When(DateTime utc, DateTime nowUtc)
    {
        var delta = nowUtc - utc;
        if (delta < TimeSpan.Zero)
            delta = TimeSpan.Zero;

        if (delta.TotalMinutes < 1)
            return "Just now";
        if (delta.TotalMinutes < 60)
            return Ago((int)delta.TotalMinutes, "min");
        if (delta.TotalHours < 24)
            return Ago((int)delta.TotalHours, "hr");
        if (delta.TotalHours < 48)
            return "Yesterday";
        if (delta.TotalDays < 7)
            return Ago((int)delta.TotalDays, "day");

        return utc.Year == nowUtc.Year
            ? utc.ToString("d MMM", CultureInfo.InvariantCulture)
            : utc.ToString("d MMM yyyy", CultureInfo.InvariantCulture);
    }

    public static string Full(DateTime utc) =>
        utc.ToString("d MMM yyyy, HH:mm", CultureInfo.InvariantCulture) + " UTC";

    public static string Badge(int count) =>
        count > 99 ? "99+" : count.ToString(CultureInfo.InvariantCulture);

    public static string UnreadLabel(int count) => count switch
    {
        <= 0 => "Notifications, none unread",
        1 => "Notifications, 1 unread",
        _ => $"Notifications, {count.ToString(CultureInfo.InvariantCulture)} unread"
    };

    private static string Ago(int count, string unit) =>
        count == 1
            ? $"1 {unit} ago"
            : $"{count.ToString(CultureInfo.InvariantCulture)} {unit}s ago";
}
