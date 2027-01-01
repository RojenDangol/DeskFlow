using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IAssignmentRuleService
{
    Task<IReadOnlyList<AssignmentRuleDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<AssignmentRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> SaveAsync(SaveAssignmentRuleRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default);
    Task<string?> FindAssigneeAsync(int? categoryId, byte priority, CancellationToken cancellationToken = default);
}

public interface IEscalationRuleService
{
    Task<IReadOnlyList<EscalationRuleDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<EscalationRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> SaveAsync(SaveEscalationRuleRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default);
    Task<int> RunAsync(int atRiskMinutes, CancellationToken cancellationToken = default);
}
