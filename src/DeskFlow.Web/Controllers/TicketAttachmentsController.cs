using DeskFlow.Application.Interfaces;
using DeskFlow.Application.Services;
using DeskFlow.Infrastructure.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize]
public sealed class TicketAttachmentsController(
    ITicketAttachmentService attachmentService,
    IAttachmentStorage attachmentStorage,
    ITicketService ticketService,
    UserManager<ApplicationUser> userManager) : Controller
{
    private bool IsStaff => User.IsInRole("Administrator") || User.IsInRole("Agent");

    [HttpPost]
    [ValidateAntiForgeryToken]
    [RequestSizeLimit(TicketAttachmentService.MaxFileSizeBytes + 1024 * 1024)]
    [RequestFormLimits(MultipartBodyLengthLimit = TicketAttachmentService.MaxFileSizeBytes + 1024 * 1024)]
    public async Task<IActionResult> Upload(int id, IFormFile? file, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var ticket = await ticketService.GetByIdAsync(id, cancellationToken);
        if (ticket is null)
            return NotFound();

        if (!IsStaff && ticket.RequesterId != userId)
            return NotFound();

        if (file is null || file.Length == 0)
        {
            TempData["Error"] = "Please choose a non-empty file to upload.";
            return RedirectToAction("Details", "Tickets", new { id });
        }

        try
        {
            await using var stream = file.OpenReadStream();
            await attachmentService.UploadAsync(
                id,
                userId,
                file.FileName,
                file.ContentType,
                file.Length,
                stream,
                cancellationToken);

            TempData["Success"] = "Attachment uploaded.";
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            TempData["Error"] = ex.Message;
        }

        return RedirectToAction("Details", "Tickets", new { id });
    }

    [HttpGet]
    public async Task<IActionResult> Download(int id, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var attachment = await attachmentService.GetByIdAsync(id, cancellationToken);
        if (attachment is null)
            return NotFound();

        var ticket = await ticketService.GetByIdAsync(attachment.TicketId, cancellationToken);
        if (ticket is null)
            return NotFound();

        if (!IsStaff && ticket.RequesterId != userId)
            return NotFound();

        var stream = await attachmentStorage.OpenReadAsync(attachment.StoredFileName, cancellationToken);
        if (stream is null)
            return NotFound();

        return File(stream, attachment.ContentType, attachment.FileName);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var attachment = await attachmentService.GetByIdAsync(id, cancellationToken);
        if (attachment is null)
            return NotFound();

        var ticket = await ticketService.GetByIdAsync(attachment.TicketId, cancellationToken);
        if (ticket is null)
            return NotFound();

        if (!IsStaff && ticket.RequesterId != userId)
            return NotFound();

        if (!IsStaff && attachment.UploadedById != userId)
        {
            TempData["Error"] = "You can only delete your own attachments.";
            return RedirectToAction("Details", "Tickets", new { id = attachment.TicketId });
        }

        var deleted = await attachmentService.DeleteAsync(id, cancellationToken);
        if (!deleted)
            return NotFound();

        TempData["Success"] = "Attachment deleted.";
        return RedirectToAction("Details", "Tickets", new { id = attachment.TicketId });
    }
}
