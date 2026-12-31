using DeskFlow.Application.Interfaces;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator,Agent")]
public sealed class SlaDashboardController(ISlaDashboardService slaDashboardService, IBusinessHoursService businessHoursService) : Controller
{
    private static readonly int[] Ranges = [7, 30, 90];

    public async Task<IActionResult> Index(int? days, CancellationToken cancellationToken)
    {
        // Only the offered ranges are honoured; anything else falls back to all time.
        int? range = days is not null && Ranges.Contains(days.Value) ? days : null;

        var dashboardTask = slaDashboardService.GetDashboardAsync(range, cancellationToken);
        var businessHoursTask = businessHoursService.GetSummaryAsync(cancellationToken);
        await Task.WhenAll(dashboardTask, businessHoursTask);

        return View(new SlaDashboardViewModel
        {
            Dashboard = await dashboardTask,
            BusinessHours = await businessHoursTask,
            Days = range
        });
    }
}
