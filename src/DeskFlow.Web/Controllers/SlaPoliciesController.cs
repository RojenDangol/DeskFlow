using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator")]
public sealed class SlaPoliciesController(ISlaPolicyService slaPolicyService, IBusinessHoursService businessHoursService) : Controller
{
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var policiesTask = slaPolicyService.GetAllAsync(cancellationToken);
        var businessHoursTask = businessHoursService.GetSummaryAsync(cancellationToken);
        await Task.WhenAll(policiesTask, businessHoursTask);

        ViewBag.BusinessHours = await businessHoursTask;
        return View(await policiesTask);
    }

    [HttpGet]
    public IActionResult Create()
    {
        PopulatePriorities();
        return View(new SlaPolicyFormViewModel());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(SlaPolicyFormViewModel model, CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid)
        {
            PopulatePriorities();
            return View(model);
        }

        try
        {
            await slaPolicyService.CreateAsync(
                new CreateSlaPolicyRequest(
                    model.Name,
                    model.Priority,
                    model.FirstResponseMinutes,
                    model.ResolutionMinutes,
                    model.IsActive),
                cancellationToken);

            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            PopulatePriorities();
            return View(model);
        }
    }

    [HttpGet]
    public async Task<IActionResult> Edit(int id, CancellationToken cancellationToken)
    {
        var policy = await slaPolicyService.GetByIdAsync(id, cancellationToken);
        if (policy is null)
            return NotFound();

        PopulatePriorities();
        return View(new SlaPolicyFormViewModel
        {
            Id = policy.Id,
            Name = policy.Name,
            Priority = policy.Priority,
            FirstResponseMinutes = policy.FirstResponseMinutes,
            ResolutionMinutes = policy.ResolutionMinutes,
            IsActive = policy.IsActive
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, SlaPolicyFormViewModel model, CancellationToken cancellationToken)
    {
        model.Id = id;

        if (!ModelState.IsValid)
        {
            PopulatePriorities();
            return View(model);
        }

        try
        {
            var updated = await slaPolicyService.UpdateAsync(
                new UpdateSlaPolicyRequest(
                    model.Id,
                    model.Name,
                    model.Priority,
                    model.FirstResponseMinutes,
                    model.ResolutionMinutes,
                    model.IsActive),
                cancellationToken);

            if (!updated)
                return NotFound();

            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            PopulatePriorities();
            return View(model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Deactivate(int id, CancellationToken cancellationToken)
    {
        var deactivated = await slaPolicyService.DeactivateAsync(id, cancellationToken);
        if (!deactivated)
            return NotFound();

        return RedirectToAction(nameof(Index));
    }

    private void PopulatePriorities()
    {
        ViewBag.Priorities = Enum.GetValues<TicketPriority>()
            .Select(p => new SelectListItem(p.ToString(), ((int)p).ToString()))
            .ToList();
    }
}
