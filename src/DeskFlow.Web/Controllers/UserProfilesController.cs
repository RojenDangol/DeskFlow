using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator")]
public sealed class UserProfilesController(IUserProfileService userProfileService) : Controller
{
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var profiles = await userProfileService.GetAllAsync(cancellationToken);
        return View(profiles);
    }

    [HttpGet]
    public async Task<IActionResult> Edit(string id, CancellationToken cancellationToken)
    {
        var profile = await userProfileService.GetByUserIdAsync(id, cancellationToken);
        if (profile is null)
            return NotFound();

        return View(ToViewModel(profile));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(string id, EditUserProfileViewModel model, CancellationToken cancellationToken)
    {
        // The route id is authoritative; ignore any UserId posted in the form.
        model.UserId = id;

        if (!ModelState.IsValid)
        {
            await PopulateReadOnlyFieldsAsync(model, cancellationToken);
            return View(model);
        }

        try
        {
            await userProfileService.SaveAsync(
                new SaveUserProfileRequest(model.UserId, model.FullName, model.Department, model.JobTitle, model.IsActive),
                cancellationToken);

            return RedirectToAction(nameof(Index));
        }
        catch (ArgumentException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            await PopulateReadOnlyFieldsAsync(model, cancellationToken);
            return View(model);
        }
    }

    private async Task PopulateReadOnlyFieldsAsync(EditUserProfileViewModel model, CancellationToken cancellationToken)
    {
        var profile = await userProfileService.GetByUserIdAsync(model.UserId, cancellationToken);
        if (profile is null)
            return;

        model.Email = profile.Email;
        model.Roles = profile.Roles;
    }

    private static EditUserProfileViewModel ToViewModel(UserProfileDto profile) => new()
    {
        UserId = profile.UserId,
        Email = profile.Email,
        Roles = profile.Roles,
        FullName = profile.FullName ?? string.Empty,
        Department = profile.Department,
        JobTitle = profile.JobTitle,
        IsActive = profile.IsActive
    };
}
