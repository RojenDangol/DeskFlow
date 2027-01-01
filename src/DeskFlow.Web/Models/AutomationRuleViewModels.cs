using DeskFlow.Application.DTOs;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Models;

public sealed class AssignmentRuleEditViewModel
{
    public int? Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public int? CategoryId { get; set; }
    public int? Priority { get; set; }
    public string? AssigneeId { get; set; }
    public int SortOrder { get; set; } = 100;
    public bool IsActive { get; set; } = true;
    public IReadOnlyList<SelectListItem> Categories { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Priorities { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Assignees { get; set; } = Array.Empty<SelectListItem>();
}

public sealed class EscalationRuleEditViewModel
{
    public int? Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public byte TriggerType { get; set; } = 2; // breached
    public byte SlaTarget { get; set; } = 3;   // any
    public int? CategoryId { get; set; }
    public int? Priority { get; set; }
    public string? AssignToUserId { get; set; }
    public int? SetPriority { get; set; }
    public bool IsActive { get; set; } = true;
    public IReadOnlyList<SelectListItem> Categories { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Priorities { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> Assignees { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> TriggerTypes { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<SelectListItem> SlaTargets { get; set; } = Array.Empty<SelectListItem>();
}

public sealed class AutomationRulesViewModel
{
    public IReadOnlyList<AssignmentRuleDto> AssignmentRules { get; set; } = Array.Empty<AssignmentRuleDto>();
    public IReadOnlyList<EscalationRuleDto> EscalationRules { get; set; } = Array.Empty<EscalationRuleDto>();
}
