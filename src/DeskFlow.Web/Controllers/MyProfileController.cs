using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Data;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize]
public sealed class MyProfileController(
    IUserProfileService userProfileService,
    IEmailService emailService,
    UserManager<ApplicationUser> userManager) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        var profile = await userProfileService.GetByUserIdAsync(userId, cancellationToken);
        if (profile is null)
            return NotFound();

        var prefs = await emailService.GetPreferencesAsync(userId, cancellationToken);

        return View(new MyProfileViewModel
        {
            Email = profile.Email,
            FullName = profile.FullName ?? string.Empty,
            Department = profile.Department,
            JobTitle = profile.JobTitle,
            EmailOnTicketCreated = prefs.EmailOnTicketCreated,
            EmailOnTicketAssigned = prefs.EmailOnTicketAssigned,
            EmailOnStatusChanged = prefs.EmailOnStatusChanged,
            EmailOnCommentAdded = prefs.EmailOnCommentAdded,
            EmailOnSlaAlert = prefs.EmailOnSlaAlert
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Index(MyProfileViewModel model, CancellationToken cancellationToken)
    {
        var userId = userManager.GetUserId(User);
        if (string.IsNullOrEmpty(userId))
            return Challenge();

        if (!ModelState.IsValid)
        {
            model.Email = User.Identity?.Name;
            return View(model);
        }

        try
        {
            await userProfileService.UpdateSelfAsync(
                new UpdateSelfProfileRequest(userId, model.FullName, model.Department, model.JobTitle),
                cancellationToken);

            await emailService.SavePreferencesAsync(
                new SaveEmailPreferencesRequest(
                    userId,
                    model.EmailOnTicketCreated,
                    model.EmailOnTicketAssigned,
                    model.EmailOnStatusChanged,
                    model.EmailOnCommentAdded,
                    model.EmailOnSlaAlert),
                cancellationToken);

            TempData["Success"] = "Your profile and email preferences have been saved.";
            return RedirectToAction(nameof(Index));
        }
        catch (ArgumentException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Email = User.Identity?.Name;
            return View(model);
        }
    }
}
