using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IAssignmentRuleRepository
{
    Task<IReadOnlyList<AssignmentRuleDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<AssignmentRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(SaveAssignmentRuleRequest request, CancellationToken cancellationToken = default);
    Task<bool> UpdateAsync(SaveAssignmentRuleRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default);
    Task<string?> FindAssigneeAsync(int? categoryId, byte priority, CancellationToken cancellationToken = default);
}

public interface IEscalationRuleRepository
{
    Task<IReadOnlyList<EscalationRuleDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<EscalationRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(SaveEscalationRuleRequest request, CancellationToken cancellationToken = default);
    Task<bool> UpdateAsync(SaveEscalationRuleRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default);
    Task<int> RunAsync(int atRiskMinutes, CancellationToken cancellationToken = default);
}
