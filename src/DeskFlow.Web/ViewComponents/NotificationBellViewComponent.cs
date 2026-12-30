using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Data;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.ViewComponents;

// Renders the navbar bell (unread badge + latest notifications) for the signed-in user.
public sealed class NotificationBellViewComponent(
    INotificationService notificationService,
    UserManager<ApplicationUser> userManager) : ViewComponent
{
    public async Task<IViewComponentResult> InvokeAsync(CancellationToken cancellationToken)
    {
        var userId = UserClaimsPrincipal.Identity?.IsAuthenticated == true
            ? userManager.GetUserId(UserClaimsPrincipal)
            : null;

        if (string.IsNullOrEmpty(userId))
            return Content(string.Empty);

        var bell = await notificationService.GetBellAsync(userId, cancellationToken);
        return View(bell);
    }
}
