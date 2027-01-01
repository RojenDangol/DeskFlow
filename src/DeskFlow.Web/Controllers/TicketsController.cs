using System.Net;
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
    ITicketAuditService ticketAuditService,
    ICannedResponseService cannedResponseService,
    IAssignmentRuleService assignmentRuleService,
    ITicketSatisfactionService ticketSatisfactionService,
    ITicketLinkService ticketLinkService,
    IEmailService emailService,
    UserManager<ApplicationUser> userManager,
    ILogger<TicketsController> logger) : Controller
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
            Attachments = await ticketAttachmentService.GetByTicketAsync(id, cancellationToken),
            AuditEvents = await ticketAuditService.GetByTicketAsync(id, IsStaff, cancellationToken),
            TicketLinks = await ticketLinkService.GetByTicketAsync(id, cancellationToken),
            Satisfaction = await ticketSatisfactionService.GetByTicketAsync(id, cancellationToken),
            SatisfactionInput = new SubmitSatisfactionViewModel { TicketId = id }
        };

        if (IsStaff)
        {
            model.Agents = await ticketService.GetAssignableAgentsAsync(cancellationToken);
            model.Statuses = Enum.GetValues<TicketStatus>()
                .Select(s => new SelectListItem(s.ToString(), ((int)s).ToString(), s == ticket.Status))
                .ToList();
            model.CannedResponses = await cannedResponseService.GetActiveAsync(cancellationToken);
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

            await TryQueueTicketCreatedEmailsAsync(id, userId, cancellationToken);

            try
            {
                var matchedAssigneeId = await assignmentRuleService.FindAssigneeAsync(model.CategoryId, (byte)model.Priority, cancellationToken);
                if (!string.IsNullOrWhiteSpace(matchedAssigneeId))
                {
                    var assigned = await ticketService.AssignAsync(id, matchedAssigneeId, null, cancellationToken);
                    if (assigned)
                    {
                        var ticket = await ticketService.GetByIdAsync(id, cancellationToken);
                        await TryQueueTicketAssignedEmailAsync(id, matchedAssigneeId, cancellationToken);
                    }
                }
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                logger.LogWarning(ex, "Auto-assignment rule failed for ticket {TicketId}.", id);
            }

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

            if (!string.IsNullOrWhiteSpace(assigneeId) && !string.Equals(assigneeId, actorId, StringComparison.Ordinal))
                await TryQueueTicketAssignedEmailAsync(id, assigneeId, cancellationToken);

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
    public async Task<IActionResult> SubmitSatisfaction(int id, SubmitSatisfactionViewModel model, CancellationToken cancellationToken)
    {
        if (id != model.TicketId)
            return BadRequest();

        var ticket = await ticketService.GetByIdAsync(id, cancellationToken);
        if (ticket is null)
            return NotFound();

        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        if (!string.Equals(ticket.RequesterId, userId, StringComparison.Ordinal))
            return Forbid();

        if (ticket.Status is not (TicketStatus.Resolved or TicketStatus.Closed))
        {
            TempData["Error"] = "Feedback can only be submitted after the ticket is resolved or closed.";
            return RedirectToAction(nameof(Details), new { id });
        }

        if (model.Rating < 1 || model.Rating > 5)
            ModelState.AddModelError(nameof(model.Rating), "Please select a rating between 1 and 5.");

        if (!ModelState.IsValid)
        {
            TempData["Error"] = "Could not submit feedback. Please select a rating (1-5) and keep comment under 1000 characters.";
            return RedirectToAction(nameof(Details), new { id });
        }

        try
        {
            await ticketSatisfactionService.SubmitAsync(
                new SubmitTicketSatisfactionRequest(id, userId, model.Rating, model.Comment),
                cancellationToken);
            TempData["Success"] = "Thank you for your feedback.";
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
    public async Task<IActionResult> CreateLink(int id, int targetTicketId, byte linkType, CancellationToken cancellationToken)
    {
        try
        {
            var userId = userManager.GetUserId(User);
            await ticketLinkService.CreateAsync(new CreateTicketLinkRequest(id, targetTicketId, linkType, userId), cancellationToken);
            TempData["Success"] = "Ticket linked successfully.";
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
    public async Task<IActionResult> DeleteLink(int id, int linkId, CancellationToken cancellationToken)
    {
        try
        {
            var userId = userManager.GetUserId(User);
            await ticketLinkService.DeleteAsync(linkId, userId, cancellationToken);
            TempData["Success"] = "Ticket link removed.";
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

            await TryQueueStatusChangedEmailAsync(id, status, actorId, cancellationToken);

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

    private async Task TryQueueTicketCreatedEmailsAsync(int ticketId, string actorId, CancellationToken cancellationToken)
    {
        try
        {
            var ticket = await ticketService.GetByIdAsync(ticketId, cancellationToken);
            if (ticket is null)
                return;

            var admins = await userManager.GetUsersInRoleAsync("Administrator");
            var agents = await userManager.GetUsersInRoleAsync("Agent");
            var recipients = admins.Concat(agents)
                .Where(u => !string.IsNullOrWhiteSpace(u.Email) && !string.Equals(u.Id, actorId, StringComparison.Ordinal))
                .DistinctBy(u => u.Id);

            var subject = $"[{ticket.TicketNumber}] New ticket: {ticket.Subject}";
            var body = BuildEmailHtml(
                "New ticket created",
                $"<p><strong>{WebUtility.HtmlEncode(ticket.TicketNumber)}</strong> was submitted by {WebUtility.HtmlEncode(ticket.RequesterName ?? ticket.RequesterEmail ?? "a requester")}.</p>" +
                $"<p><strong>Subject:</strong> {WebUtility.HtmlEncode(ticket.Subject)}<br/>" +
                $"<strong>Priority:</strong> {ticket.Priority}<br/>" +
                $"<strong>Category:</strong> {WebUtility.HtmlEncode(ticket.CategoryName ?? "Uncategorized")}</p>");

            foreach (var recipient in recipients)
            {
                await emailService.TryQueueForUserAsync(
                    recipient.Id,
                    recipient.Email!,
                    recipient.UserName,
                    EmailEventType.TicketCreated,
                    subject,
                    body,
                    cancellationToken);
            }
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            logger.LogWarning(ex, "Could not queue new-ticket emails for ticket {TicketId}.", ticketId);
        }
    }

    private async Task TryQueueTicketAssignedEmailAsync(int ticketId, string assigneeId, CancellationToken cancellationToken)
    {
        try
        {
            var ticket = await ticketService.GetByIdAsync(ticketId, cancellationToken);
            var assignee = await userManager.FindByIdAsync(assigneeId);
            if (ticket is null || assignee is null || string.IsNullOrWhiteSpace(assignee.Email))
                return;

            var subject = $"[{ticket.TicketNumber}] Assigned to you: {ticket.Subject}";
            var body = BuildEmailHtml(
                "Ticket assigned to you",
                $"<p>Ticket <strong>{WebUtility.HtmlEncode(ticket.TicketNumber)}</strong> has been assigned to you.</p>" +
                $"<p><strong>Subject:</strong> {WebUtility.HtmlEncode(ticket.Subject)}<br/>" +
                $"<strong>Priority:</strong> {ticket.Priority}<br/>" +
                $"<strong>Status:</strong> {ticket.Status}</p>");

            await emailService.TryQueueForUserAsync(
                assignee.Id,
                assignee.Email,
                assignee.UserName,
                EmailEventType.TicketAssigned,
                subject,
                body,
                cancellationToken);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            logger.LogWarning(ex, "Could not queue assignment email for ticket {TicketId}.", ticketId);
        }
    }

    private async Task TryQueueStatusChangedEmailAsync(int ticketId, TicketStatus newStatus, string? actorId, CancellationToken cancellationToken)
    {
        try
        {
            var ticket = await ticketService.GetByIdAsync(ticketId, cancellationToken);
            if (ticket is null
                || string.IsNullOrWhiteSpace(ticket.RequesterEmail)
                || string.Equals(ticket.RequesterId, actorId, StringComparison.Ordinal))
            {
                return;
            }

            var subject = $"[{ticket.TicketNumber}] Status updated to {newStatus}";
            var body = BuildEmailHtml(
                "Ticket status updated",
                $"<p>The status of ticket <strong>{WebUtility.HtmlEncode(ticket.TicketNumber)}</strong> ({WebUtility.HtmlEncode(ticket.Subject)}) is now <strong>{newStatus}</strong>.</p>");

            await emailService.TryQueueForUserAsync(
                ticket.RequesterId,
                ticket.RequesterEmail,
                ticket.RequesterName,
                EmailEventType.StatusChanged,
                subject,
                body,
                cancellationToken);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            logger.LogWarning(ex, "Could not queue status-change email for ticket {TicketId}.", ticketId);
        }
    }

    private static string BuildEmailHtml(string heading, string innerHtml) =>
        $"""
        <div style="font-family: system-ui, -apple-system, sans-serif; max-width: 560px; margin: 0 auto; padding: 24px; color: #1f2937;">
            <h2 style="margin: 0 0 12px; color: #111827;">{WebUtility.HtmlEncode(heading)}</h2>
            <div style="line-height: 1.55;">{innerHtml}</div>
            <p style="margin: 20px 0 0; font-size: 13px; color: #6b7280;">Sent via DeskFlow Helpdesk.</p>
        </div>
        """;
}

