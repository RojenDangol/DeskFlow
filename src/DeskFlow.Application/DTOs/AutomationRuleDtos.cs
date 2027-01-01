namespace DeskFlow.Application.DTOs;

public sealed class AssignmentRuleDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public int? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public byte? Priority { get; set; }
    public string AssigneeId { get; set; } = string.Empty;
    public string? AssigneeName { get; set; }
    public int SortOrder { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? UpdatedAtUtc { get; set; }
}

public sealed record SaveAssignmentRuleRequest(int? Id, string Name, int? CategoryId, byte? Priority, string AssigneeId, int SortOrder, bool IsActive);

public sealed class EscalationRuleDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public byte TriggerType { get; set; } // 1 AtRisk, 2 Breached
    public byte SlaTarget { get; set; }   // 1 FirstResponse,2 Resolution,3 Any
    public int? CategoryId { get; set; }
    public string? CategoryName { get; set; }
    public byte? Priority { get; set; }
    public string? AssignToUserId { get; set; }
    public string? AssignToName { get; set; }
    public byte? SetPriority { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? UpdatedAtUtc { get; set; }
}

public sealed record SaveEscalationRuleRequest(int? Id, string Name, byte TriggerType, byte SlaTarget, int? CategoryId, byte? Priority, string? AssignToUserId, byte? SetPriority, bool IsActive);
