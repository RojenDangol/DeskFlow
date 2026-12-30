using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IUserProfileRepository
{
    Task<IReadOnlyList<UserProfileDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<UserProfileDto?> GetByUserIdAsync(string userId, CancellationToken cancellationToken = default);
    Task SaveAsync(SaveUserProfileRequest request, CancellationToken cancellationToken = default);
    Task UpdateSelfAsync(UpdateSelfProfileRequest request, CancellationToken cancellationToken = default);
}
