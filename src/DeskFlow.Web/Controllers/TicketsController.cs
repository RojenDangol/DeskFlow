using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Infrastructure.Data;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Controllers;

[Authorize]
public sealed class TicketsController(
    ITicketService ticketService,
    ICategoryService categoryService,
    ITicketCommentService ticketCommentService,
    ITicketAttachmentService ticketAttachmentService,
    UserManager<ApplicationUser> userManager) : Controller
{
    private bool IsStaff => User.IsInRole("Administrator") || User.IsInRole("Agent");

    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        if (IsStaff)
        {
            var allTickets = await ticketService.GetAllAsync(cancellationToken);
            return View(allTickets);
        }

        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var myTickets = await ticketService.GetByRequesterAsync(userId, cancellationToken);
        return View(myTickets);
    }

    public async Task<IActionResult> Details(int id, CancellationToken cancellationToken)
    {
        var ticket = await ticketService.GetByIdAsync(id, cancellationToken);
        if (ticket is null)
            return NotFound();

        var userId = userManager.GetUserId(User);
        if (!IsStaff && ticket.RequesterId != userId)
            return NotFound();

        var model = new TicketDetailsViewModel
        {
            Ticket = ticket,
            CurrentUserId = userId,
            Comments = await ticketCommentService.GetByTicketAsync(id, IsStaff, cancellationToken),
            Attachments = await ticketAttachmentService.GetByTicketAsync(id, cancellationToken)
        };

        if (IsStaff)
        {
            model.Agents = await ticketService.GetAssignableAgentsAsync(cancellationToken);
            model.Statuses = Enum.GetValues<TicketStatus>()
                .Select(s => new SelectListItem(s.ToString(), ((int)s).ToString(), s == ticket.Status))
                .ToList();
        }

        return View(model);
    }

    [HttpGet]
    public async Task<IActionResult> Create(CancellationToken cancellationToken)
    {
        await PopulateCreateListsAsync(cancellationToken);
        return View(new CreateTicketViewModel());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CreateTicketViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid)
        {
            await PopulateCreateListsAsync(cancellationToken);
            return View(model);
        }

        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        try
        {
            var id = await ticketService.CreateAsync(
                new CreateTicketRequest(
                    model.Subject,
                    model.Description,
                    model.Priority,
                    model.CategoryId,
                    userId),
                cancellationToken);

            TempData["Success"] = "Ticket created.";
            return RedirectToAction(nameof(Details), new { id });
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            await PopulateCreateListsAsync(cancellationToken);
            return View(model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    [Authorize(Roles = "Administrator,Agent")]
    public async Task<IActionResult> Assign(int id, string? assigneeId, CancellationToken cancellationToken)
    {
        try
        {
            var actorId = userManager.GetUserId(User);
            var assigned = await ticketService.AssignAsync(id, assigneeId ?? string.Empty, actorId, cancellationToken);
            if (!assigned)
                return NotFound();

            TempData["Success"] = "Ticket assigned.";
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            TempData["Error"] = ex.Message;
        }

        return RedirectToAction(nameof(Details), new { id });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    [Authorize(Roles = "Administrator,Agent")]
    public async Task<IActionResult> ChangeStatus(int id, TicketStatus status, CancellationToken cancellationToken)
    {
        try
        {
            var actorId = userManager.GetUserId(User);
            var changed = await ticketService.ChangeStatusAsync(id, status, actorId, cancellationToken);
            if (!changed)
                return NotFound();

            TempData["Success"] = $"Ticket status changed to {status}.";
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            TempData["Error"] = ex.Message;
        }

        return RedirectToAction(nameof(Details), new { id });
    }

    private async Task PopulateCreateListsAsync(CancellationToken cancellationToken)
    {
        ViewBag.Priorities = Enum.GetValues<TicketPriority>()
            .Select(p => new SelectListItem(p.ToString(), ((int)p).ToString()))
            .ToList();

        var categories = await categoryService.GetAllAsync(cancellationToken);
        ViewBag.Categories = categories
            .Where(c => c.IsActive)
            .Select(c => new SelectListItem(c.Name, c.Id.ToString()))
            .ToList();
    }
}
