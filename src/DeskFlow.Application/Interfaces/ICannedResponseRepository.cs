using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ICannedResponseRepository
{
    Task<IReadOnlyList<CannedResponseDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<IReadOnlyList<CannedResponseDto>> GetActiveAsync(CancellationToken cancellationToken = default);
    Task<CannedResponseDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateCannedResponseRequest request, CancellationToken cancellationToken = default);
    Task<bool> UpdateAsync(UpdateCannedResponseRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default);
}
