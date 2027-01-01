using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Data;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator,Agent")]
public sealed class CannedResponsesController(ICannedResponseService service, UserManager<ApplicationUser> userManager) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var items = await service.GetAllAsync(cancellationToken);
        return View(items);
    }

    [HttpGet]
    public IActionResult Create() => View(new CannedResponseViewModel());

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CannedResponseViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid)
            return View(model);

        try
        {
            await service.CreateAsync(
                new CreateCannedResponseRequest(model.Title, model.Body, userManager.GetUserId(User)),
                cancellationToken);
            TempData["Success"] = "Canned response created.";
            return RedirectToAction(nameof(Index));
        }
        catch (ArgumentException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View(model);
        }
    }

    [HttpGet]
    public async Task<IActionResult> Edit(int id, CancellationToken cancellationToken)
    {
        var item = await service.GetByIdAsync(id, cancellationToken);
        if (item is null)
            return NotFound();

        return View(new CannedResponseViewModel { Id = item.Id, Title = item.Title, Body = item.Body, IsActive = item.IsActive });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(CannedResponseViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid)
            return View(model);

        try
        {
            var updated = await service.UpdateAsync(
                new UpdateCannedResponseRequest(model.Id, model.Title, model.Body, model.IsActive),
                cancellationToken);
            if (!updated)
                return NotFound();

            TempData["Success"] = "Canned response updated.";
            return RedirectToAction(nameof(Index));
        }
        catch (ArgumentException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View(model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Deactivate(int id, CancellationToken cancellationToken)
    {
        var deactivated = await service.DeactivateAsync(id, cancellationToken);
        if (!deactivated)
            return NotFound();

        TempData["Success"] = "Canned response deactivated.";
        return RedirectToAction(nameof(Index));
    }
}
