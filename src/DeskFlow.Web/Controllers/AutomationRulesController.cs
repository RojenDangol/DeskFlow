using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Controllers;

[Authorize(Roles = "Administrator")]
public sealed class AutomationRulesController(
    IAssignmentRuleService assignmentRuleService,
    IEscalationRuleService escalationRuleService,
    ICategoryService categoryService,
    ITicketService ticketService) : Controller
{
    [HttpGet]
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        var assignmentTask = assignmentRuleService.GetAllAsync(cancellationToken);
        var escalationTask = escalationRuleService.GetAllAsync(cancellationToken);
        await Task.WhenAll(assignmentTask, escalationTask);
        return View(new AutomationRulesViewModel
        {
            AssignmentRules = await assignmentTask,
            EscalationRules = await escalationTask
        });
    }

    [HttpGet]
    public async Task<IActionResult> CreateAssignment(CancellationToken cancellationToken)
        => View("AssignmentRuleForm", await BuildAssignmentModelAsync(new AssignmentRuleEditViewModel(), cancellationToken));

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateAssignment(AssignmentRuleEditViewModel model, CancellationToken cancellationToken)
        => await SaveAssignmentAsync(model, cancellationToken);

    [HttpGet]
    public async Task<IActionResult> EditAssignment(int id, CancellationToken cancellationToken)
    {
        var rule = await assignmentRuleService.GetByIdAsync(id, cancellationToken);
        if (rule is null) return NotFound();
        return View("AssignmentRuleForm", await BuildAssignmentModelAsync(new AssignmentRuleEditViewModel
        {
            Id = rule.Id,
            Name = rule.Name,
            CategoryId = rule.CategoryId,
            Priority = rule.Priority,
            AssigneeId = rule.AssigneeId,
            SortOrder = rule.SortOrder,
            IsActive = rule.IsActive
        }, cancellationToken));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> EditAssignment(AssignmentRuleEditViewModel model, CancellationToken cancellationToken)
        => await SaveAssignmentAsync(model, cancellationToken);

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> DeactivateAssignment(int id, CancellationToken cancellationToken)
    {
        await assignmentRuleService.DeactivateAsync(id, cancellationToken);
        TempData["Success"] = "Assignment rule deactivated.";
        return RedirectToAction(nameof(Index));
    }

    [HttpGet]
    public async Task<IActionResult> CreateEscalation(CancellationToken cancellationToken)
        => View("EscalationRuleForm", await BuildEscalationModelAsync(new EscalationRuleEditViewModel(), cancellationToken));

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateEscalation(EscalationRuleEditViewModel model, CancellationToken cancellationToken)
        => await SaveEscalationAsync(model, cancellationToken);

    [HttpGet]
    public async Task<IActionResult> EditEscalation(int id, CancellationToken cancellationToken)
    {
        var rule = await escalationRuleService.GetByIdAsync(id, cancellationToken);
        if (rule is null) return NotFound();
        return View("EscalationRuleForm", await BuildEscalationModelAsync(new EscalationRuleEditViewModel
        {
            Id = rule.Id,
            Name = rule.Name,
            TriggerType = rule.TriggerType,
            SlaTarget = rule.SlaTarget,
            CategoryId = rule.CategoryId,
            Priority = rule.Priority,
            AssignToUserId = rule.AssignToUserId,
            SetPriority = rule.SetPriority,
            IsActive = rule.IsActive
        }, cancellationToken));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> EditEscalation(EscalationRuleEditViewModel model, CancellationToken cancellationToken)
        => await SaveEscalationAsync(model, cancellationToken);

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> DeactivateEscalation(int id, CancellationToken cancellationToken)
    {
        await escalationRuleService.DeactivateAsync(id, cancellationToken);
        TempData["Success"] = "Escalation rule deactivated.";
        return RedirectToAction(nameof(Index));
    }

    private async Task<IActionResult> SaveAssignmentAsync(AssignmentRuleEditViewModel model, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(model.Name)) ModelState.AddModelError(nameof(model.Name), "Rule name is required.");
        if (string.IsNullOrWhiteSpace(model.AssigneeId)) ModelState.AddModelError(nameof(model.AssigneeId), "Assignee is required.");
        if (!ModelState.IsValid) return View("AssignmentRuleForm", await BuildAssignmentModelAsync(model, cancellationToken));

        try
        {
            await assignmentRuleService.SaveAsync(new SaveAssignmentRuleRequest(
                model.Id, model.Name, model.CategoryId, model.Priority.HasValue ? (byte)model.Priority.Value : null,
                model.AssigneeId!, model.SortOrder, model.IsActive), cancellationToken);
            TempData["Success"] = "Assignment rule saved.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View("AssignmentRuleForm", await BuildAssignmentModelAsync(model, cancellationToken));
        }
    }

    private async Task<IActionResult> SaveEscalationAsync(EscalationRuleEditViewModel model, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(model.Name)) ModelState.AddModelError(nameof(model.Name), "Rule name is required.");
        if (string.IsNullOrWhiteSpace(model.AssignToUserId) && !model.SetPriority.HasValue)
            ModelState.AddModelError(string.Empty, "Select at least one escalation action (assign or set priority).");
        if (!ModelState.IsValid) return View("EscalationRuleForm", await BuildEscalationModelAsync(model, cancellationToken));

        try
        {
            await escalationRuleService.SaveAsync(new SaveEscalationRuleRequest(
                model.Id, model.Name, model.TriggerType, model.SlaTarget,
                model.CategoryId, model.Priority.HasValue ? (byte)model.Priority.Value : null,
                model.AssignToUserId, model.SetPriority.HasValue ? (byte)model.SetPriority.Value : null, model.IsActive), cancellationToken);
            TempData["Success"] = "Escalation rule saved.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View("EscalationRuleForm", await BuildEscalationModelAsync(model, cancellationToken));
        }
    }

    private async Task<AssignmentRuleEditViewModel> BuildAssignmentModelAsync(AssignmentRuleEditViewModel model, CancellationToken cancellationToken)
    {
        var categories = await categoryService.GetAllAsync(cancellationToken);
        var agents = await ticketService.GetAssignableAgentsAsync(cancellationToken);
        model.Categories = new[] { new SelectListItem("Any category", "") }.Concat(categories.OrderBy(c => c.Name).Select(c => new SelectListItem(c.Name, c.Id.ToString(), model.CategoryId == c.Id))).ToList();
        model.Priorities = new[] { new SelectListItem("Any priority", "") }.Concat(Enum.GetValues<TicketPriority>().Select(p => new SelectListItem(p.ToString(), ((int)p).ToString(), model.Priority == (int)p))).ToList();
        model.Assignees = new[] { new SelectListItem("Select assignee", "") }.Concat(agents.OrderBy(a => a.DisplayName).Select(a => new SelectListItem(a.DisplayName, a.UserId, model.AssigneeId == a.UserId))).ToList();
        return model;
    }

    private async Task<EscalationRuleEditViewModel> BuildEscalationModelAsync(EscalationRuleEditViewModel model, CancellationToken cancellationToken)
    {
        var categories = await categoryService.GetAllAsync(cancellationToken);
        var agents = await ticketService.GetAssignableAgentsAsync(cancellationToken);
        model.Categories = new[] { new SelectListItem("Any category", "") }.Concat(categories.OrderBy(c => c.Name).Select(c => new SelectListItem(c.Name, c.Id.ToString(), model.CategoryId == c.Id))).ToList();
        model.Priorities = new[] { new SelectListItem("Any priority", "") }.Concat(Enum.GetValues<TicketPriority>().Select(p => new SelectListItem(p.ToString(), ((int)p).ToString(), model.Priority == (int)p))).ToList();
        model.Assignees = new[] { new SelectListItem("No assignee change", "") }.Concat(agents.OrderBy(a => a.DisplayName).Select(a => new SelectListItem(a.DisplayName, a.UserId, model.AssignToUserId == a.UserId))).ToList();
        model.TriggerTypes = new List<SelectListItem> { new("At risk", "1", model.TriggerType == 1), new("Breached", "2", model.TriggerType == 2) };
        model.SlaTargets = new List<SelectListItem> { new("First response", "1", model.SlaTarget == 1), new("Resolution", "2", model.SlaTarget == 2), new("Any target", "3", model.SlaTarget == 3) };
        var setPriorityItems = new List<SelectListItem> { new("No priority change", "") };
        setPriorityItems.AddRange(Enum.GetValues<TicketPriority>().Select(p => new SelectListItem(p.ToString(), ((int)p).ToString(), model.SetPriority == (int)p)));
        ViewBag.SetPriorities = setPriorityItems;
        return model;
    }
}
