using System.Net;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Infrastructure.Data;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize]
public sealed class TicketCommentsController(
    ITicketCommentService commentService,
    ITicketService ticketService,
    IEmailService emailService,
    ITicketAuditService auditService,
    UserManager<ApplicationUser> userManager,
    ILogger<TicketCommentsController> logger) : Controller
{
    private bool IsStaff => User.IsInRole("Administrator") || User.IsInRole("Agent");
    private bool IsAdmin => User.IsInRole("Administrator");

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(AddTicketCommentViewModel model, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var ticket = await ticketService.GetByIdAsync(model.TicketId, cancellationToken);
        if (ticket is null)
            return NotFound();

        if (!IsStaff && ticket.RequesterId != userId)
            return NotFound();

        if (!ModelState.IsValid)
        {
            TempData["Error"] = "Comment cannot be empty and must be 10000 characters or fewer.";
            return RedirectToAction("Details", "Tickets", new { id = model.TicketId });
        }

        try
        {
            await commentService.CreateAsync(
                new CreateTicketCommentRequest(model.TicketId, userId, model.Body, model.IsInternal),
                IsStaff,
                cancellationToken);

            await TryQueueCommentEmailsAsync(ticket, userId, model.Body, model.IsInternal, cancellationToken);

            TempData["Success"] = model.IsInternal ? "Internal note added." : "Comment added.";
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            TempData["Error"] = ex.Message;
        }

        return RedirectToAction("Details", "Tickets", new { id = model.TicketId });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var comment = await commentService.GetByIdAsync(id, cancellationToken);
        if (comment is null)
            return NotFound();

        var ticket = await ticketService.GetByIdAsync(comment.TicketId, cancellationToken);
        if (ticket is null)
            return NotFound();

        if (!IsStaff && ticket.RequesterId != userId)
            return NotFound();

        try
        {
            var deleted = await commentService.DeleteAsync(id, userId, IsAdmin, cancellationToken);
            if (deleted)
            {
                await auditService.LogAsync(new CreateTicketAuditEventRequest(
                    comment.TicketId,
                    userId,
                    comment.IsInternal ? TicketAuditEventType.InternalNoteDeleted : TicketAuditEventType.CommentDeleted,
                    comment.IsInternal ? "Internal note deleted" : "Comment deleted",
                    null),
                    cancellationToken);

                TempData["Success"] = "Comment deleted.";
            }
            else
            {
                TempData["Error"] = "You can only delete your own comments.";
            }
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            TempData["Error"] = ex.Message;
        }

        return RedirectToAction("Details", "Tickets", new { id = comment.TicketId });
    }

    private async Task TryQueueCommentEmailsAsync(
        TicketDto ticket,
        string actorId,
        string commentBody,
        bool isInternal,
        CancellationToken cancellationToken)
    {
        try
        {
            var recipients = new Dictionary<string, (string Email, string? Name)>(StringComparer.Ordinal);

            if (!isInternal
                && !string.IsNullOrWhiteSpace(ticket.RequesterEmail)
                && !string.Equals(ticket.RequesterId, actorId, StringComparison.Ordinal))
            {
                recipients[ticket.RequesterId] = (ticket.RequesterEmail, ticket.RequesterName);
            }

            if (!string.IsNullOrWhiteSpace(ticket.AssigneeId)
                && !string.Equals(ticket.AssigneeId, actorId, StringComparison.Ordinal))
            {
                var assignee = await userManager.FindByIdAsync(ticket.AssigneeId);
                if (assignee is not null && !string.IsNullOrWhiteSpace(assignee.Email))
                    recipients[assignee.Id] = (assignee.Email, assignee.UserName);
            }

            // If no assignee is set (or an internal note was posted), include staff so nothing is missed.
            if (isInternal || string.IsNullOrWhiteSpace(ticket.AssigneeId))
            {
                var admins = await userManager.GetUsersInRoleAsync("Administrator");
                var agents = await userManager.GetUsersInRoleAsync("Agent");
                foreach (var staff in admins.Concat(agents))
                {
                    if (!string.IsNullOrWhiteSpace(staff.Email)
                        && !string.Equals(staff.Id, actorId, StringComparison.Ordinal))
                    {
                        recipients.TryAdd(staff.Id, (staff.Email, staff.UserName));
                    }
                }
            }

            if (recipients.Count == 0)
                return;

            var label = isInternal ? "Internal note" : "New comment";
            var subject = $"[{ticket.TicketNumber}] {label}: {ticket.Subject}";
            var preview = commentBody.Trim();
            if (preview.Length > 500)
                preview = preview[..500] + "...";

            var body = $"""
                <div style="font-family: system-ui, -apple-system, sans-serif; max-width: 560px; margin: 0 auto; padding: 24px; color: #1f2937;">
                    <h2 style="margin: 0 0 12px; color: #111827;">{WebUtility.HtmlEncode(label)} on {WebUtility.HtmlEncode(ticket.TicketNumber)}</h2>
                    <p style="margin: 0 0 12px;"><strong>Subject:</strong> {WebUtility.HtmlEncode(ticket.Subject)}</p>
                    <blockquote style="margin: 0; padding: 12px 16px; border-left: 3px solid #6366f1; background: #f8fafc; white-space: pre-wrap;">{WebUtility.HtmlEncode(preview)}</blockquote>
                    <p style="margin: 20px 0 0; font-size: 13px; color: #6b7280;">Sent via DeskFlow Helpdesk.</p>
                </div>
                """;

            foreach (var (recipientId, (email, name)) in recipients)
            {
                await emailService.TryQueueForUserAsync(
                    recipientId,
                    email,
                    name,
                    EmailEventType.CommentAdded,
                    subject,
                    body,
                    cancellationToken);
            }
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            logger.LogWarning(ex, "Could not queue comment emails for ticket {TicketId}.", ticket.Id);
        }
    }
}
