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

        return View(new MyProfileViewModel
        {
            Email = profile.Email,
            FullName = profile.FullName ?? string.Empty,
            Department = profile.Department,
            JobTitle = profile.JobTitle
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

            TempData["Success"] = "Your profile has been saved.";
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
