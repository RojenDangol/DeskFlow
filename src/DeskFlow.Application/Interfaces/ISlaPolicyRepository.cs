using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ISlaPolicyRepository
{
    Task<IReadOnlyList<SlaPolicyDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<SlaPolicyDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<SlaPolicyDto?> GetActiveByPriorityAsync(int priority, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateSlaPolicyRequest request, CancellationToken cancellationToken = default);
    Task<bool> UpdateAsync(UpdateSlaPolicyRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default);
}
