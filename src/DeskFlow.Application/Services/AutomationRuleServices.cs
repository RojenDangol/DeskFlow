using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class AssignmentRuleService(IAssignmentRuleRepository repository) : IAssignmentRuleService
{
    public Task<IReadOnlyList<AssignmentRuleDto>> GetAllAsync(CancellationToken cancellationToken = default) => repository.GetAllAsync(cancellationToken);
    public Task<AssignmentRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default) => repository.GetByIdAsync(id, cancellationToken);
    public Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(id);
        return repository.DeactivateAsync(id, cancellationToken);
    }

    public Task<string?> FindAssigneeAsync(int? categoryId, byte priority, CancellationToken cancellationToken = default)
        => repository.FindAssigneeAsync(categoryId, priority, cancellationToken);

    public async Task<int> SaveAsync(SaveAssignmentRuleRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        if (string.IsNullOrWhiteSpace(request.Name)) throw new ArgumentException("Rule name is required.", nameof(request));
        if (string.IsNullOrWhiteSpace(request.AssigneeId)) throw new ArgumentException("Assignee is required.", nameof(request));
        if (request.Priority.HasValue && (request.Priority.Value < 1 || request.Priority.Value > 4)) throw new ArgumentException("Priority is invalid.", nameof(request));
        if (request.SortOrder < 0) throw new ArgumentException("Sort order cannot be negative.", nameof(request));

        var normalized = request with { Name = request.Name.Trim(), AssigneeId = request.AssigneeId.Trim(), CategoryId = request.CategoryId > 0 ? request.CategoryId : null };
        if (normalized.Id.HasValue && normalized.Id.Value > 0)
        {
            var ok = await repository.UpdateAsync(normalized, cancellationToken);
            return ok ? normalized.Id.Value : 0;
        }
        return await repository.CreateAsync(normalized, cancellationToken);
    }
}

public sealed class EscalationRuleService(IEscalationRuleRepository repository) : IEscalationRuleService
{
    public Task<IReadOnlyList<EscalationRuleDto>> GetAllAsync(CancellationToken cancellationToken = default) => repository.GetAllAsync(cancellationToken);
    public Task<EscalationRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default) => repository.GetByIdAsync(id, cancellationToken);
    public Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(id);
        return repository.DeactivateAsync(id, cancellationToken);
    }

    public Task<int> RunAsync(int atRiskMinutes, CancellationToken cancellationToken = default)
        => repository.RunAsync(Math.Clamp(atRiskMinutes, 1, 1440), cancellationToken);

    public async Task<int> SaveAsync(SaveEscalationRuleRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        if (string.IsNullOrWhiteSpace(request.Name)) throw new ArgumentException("Rule name is required.", nameof(request));
        if (request.TriggerType is not (1 or 2)) throw new ArgumentException("Trigger type is invalid.", nameof(request));
        if (request.SlaTarget is not (1 or 2 or 3)) throw new ArgumentException("SLA target is invalid.", nameof(request));
        if (string.IsNullOrWhiteSpace(request.AssignToUserId) && !request.SetPriority.HasValue)
            throw new ArgumentException("Select at least one escalation action.", nameof(request));
        if (request.Priority.HasValue && (request.Priority.Value < 1 || request.Priority.Value > 4)) throw new ArgumentException("Priority is invalid.", nameof(request));
        if (request.SetPriority.HasValue && (request.SetPriority.Value < 1 || request.SetPriority.Value > 4)) throw new ArgumentException("Set priority is invalid.", nameof(request));

        var normalized = request with
        {
            Name = request.Name.Trim(),
            CategoryId = request.CategoryId > 0 ? request.CategoryId : null,
            AssignToUserId = string.IsNullOrWhiteSpace(request.AssignToUserId) ? null : request.AssignToUserId.Trim()
        };
        if (normalized.Id.HasValue && normalized.Id.Value > 0)
        {
            var ok = await repository.UpdateAsync(normalized, cancellationToken);
            return ok ? normalized.Id.Value : 0;
        }
        return await repository.CreateAsync(normalized, cancellationToken);
    }
}
