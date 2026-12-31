using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Data;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize]
public sealed class NotificationsController(
    INotificationService notificationService,
    UserManager<ApplicationUser> userManager) : Controller
{
    private const int PageSize = 50;

    public async Task<IActionResult> Index(string? filter, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var normalized = NotificationFilters.Normalize(filter);
        var unreadOnly = normalized == NotificationFilters.Unread;

        // Ask for one extra row to know whether there is more history than the page shows.
        var itemsTask = notificationService.GetForUserAsync(userId, PageSize + 1, unreadOnly, cancellationToken);
        var countTask = notificationService.GetUnreadCountAsync(userId, cancellationToken);
        await Task.WhenAll(itemsTask, countTask);

        var items = await itemsTask;
        return View(new NotificationsViewModel
        {
            Filter = normalized,
            UnreadCount = await countTask,
            Take = PageSize,
            Items = items.Take(PageSize).ToList(),
            HasMore = items.Count > PageSize
        });
    }

    // Clicking a notification marks it as read and takes the user to the ticket it is about.
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Open(int id, string? filter, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var ticketId = await notificationService.MarkReadAsync(id, userId, cancellationToken);
        if (ticketId is null)
            return NotFound();

        if (ticketId > 0)
            return RedirectToAction("Details", "Tickets", new { id = ticketId.Value });

        return RedirectToAction(nameof(Index), new { filter = NotificationFilters.Normalize(filter) });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkRead(int id, string? filter, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var ticketId = await notificationService.MarkReadAsync(id, userId, cancellationToken);
        if (ticketId is null)
            return NotFound();

        TempData["Success"] = "Notification marked as read.";
        return RedirectToAction(nameof(Index), new { filter = NotificationFilters.Normalize(filter) });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkAllRead(string? filter, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var updated = await notificationService.MarkAllReadAsync(userId, cancellationToken);
        TempData["Success"] = updated switch
        {
            0 => "You had no unread notifications.",
            1 => "1 notification marked as read.",
            _ => $"{updated} notifications marked as read."
        };
        return RedirectToAction(nameof(Index), new { filter = NotificationFilters.Normalize(filter) });
    }
}
