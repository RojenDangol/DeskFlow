using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator,Agent")]
public sealed class ReportsController(
    IReportService reportService,
    ICategoryService categoryService,
    ITicketService ticketService) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index([FromQuery] ReportsIndexViewModel query, CancellationToken cancellationToken)
    {
        var model = await BuildModelAsync(query, cancellationToken);
        return View(model);
    }

    [HttpGet]
    public async Task<IActionResult> Export([FromQuery] ReportsIndexViewModel query, CancellationToken cancellationToken)
    {
        var model = await BuildModelAsync(query, cancellationToken);
        var csv = reportService.BuildTicketsCsv(model.Rows);
        var name = $"deskflow-tickets-{DateTime.UtcNow:yyyyMMdd-HHmm}Z.csv";
        return File(csv, "text/csv; charset=utf-8", name);
    }

    private async Task<ReportsIndexViewModel> BuildModelAsync(ReportsIndexViewModel query, CancellationToken cancellationToken)
    {
        // Normalize dates as UTC day boundaries (from inclusive, to inclusive day -> exclusive upper bound).
        DateTime? fromUtc = query.From?.Date;
        DateTime? toUtcExclusive = query.To?.Date.AddDays(1);
        if (fromUtc.HasValue) fromUtc = DateTime.SpecifyKind(fromUtc.Value, DateTimeKind.Utc);
        if (toUtcExclusive.HasValue) toUtcExclusive = DateTime.SpecifyKind(toUtcExclusive.Value, DateTimeKind.Utc);

        var filter = new TicketReportFilter(
            fromUtc,
            toUtcExclusive,
            query.Status is > 0 ? (byte?)query.Status.Value : null,
            query.Priority is > 0 ? (byte?)query.Priority.Value : null,
            query.CategoryId is > 0 ? query.CategoryId : null,
            query.AssigneeId,
            query.Search);

        var rowsTask = reportService.GetTicketsAsync(filter, cancellationToken);
        var categoriesTask = categoryService.GetAllAsync(cancellationToken);
        var agentsTask = ticketService.GetAssignableAgentsAsync(cancellationToken);
        await Task.WhenAll(rowsTask, categoriesTask, agentsTask);

        var categories = await categoriesTask;
        var agents = await agentsTask;

        return new ReportsIndexViewModel
        {
            From = query.From,
            To = query.To,
            Status = query.Status,
            Priority = query.Priority,
            CategoryId = query.CategoryId,
            AssigneeId = query.AssigneeId,
            Search = query.Search,
            Rows = await rowsTask,
            Categories = BuildCategoryOptions(categories, query.CategoryId),
            Assignees = BuildAssigneeOptions(agents, query.AssigneeId),
            Statuses = BuildStatusOptions(query.Status),
            Priorities = BuildPriorityOptions(query.Priority)
        };
    }

    private static IReadOnlyList<SelectListItem> BuildCategoryOptions(IEnumerable<CategoryDto> categories, int? selected)
    {
        var items = new List<SelectListItem> { new("All categories", "") };
        foreach (var c in categories.OrderBy(c => c.Name))
            items.Add(new SelectListItem(c.Name, c.Id.ToString(), selected == c.Id));
        return items;
    }

    private static IReadOnlyList<SelectListItem> BuildAssigneeOptions(IEnumerable<TicketAgentDto> agents, string? selected)
    {
        var items = new List<SelectListItem> { new("All assignees", "") };
        foreach (var a in agents.OrderBy(a => a.DisplayName))
            items.Add(new SelectListItem(a.DisplayName, a.UserId, string.Equals(selected, a.UserId, StringComparison.Ordinal)));
        return items;
    }

    private static IReadOnlyList<SelectListItem> BuildStatusOptions(int? selected)
    {
        var items = new List<SelectListItem> { new("All statuses", "") };
        foreach (var s in Enum.GetValues<TicketStatus>())
            items.Add(new SelectListItem(s.ToString(), ((int)s).ToString(), selected == (int)s));
        return items;
    }

    private static IReadOnlyList<SelectListItem> BuildPriorityOptions(int? selected)
    {
        var items = new List<SelectListItem> { new("All priorities", "") };
        foreach (var p in Enum.GetValues<TicketPriority>())
            items.Add(new SelectListItem(p.ToString(), ((int)p).ToString(), selected == (int)p));
        return items;
    }
}
