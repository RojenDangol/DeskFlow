using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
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
    UserManager<ApplicationUser> userManager) : Controller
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
}
