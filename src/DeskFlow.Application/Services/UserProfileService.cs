using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class UserProfileService(IUserProfileRepository repository) : IUserProfileService
{
    public Task<IReadOnlyList<UserProfileDto>> GetAllAsync(CancellationToken cancellationToken = default)
        => repository.GetAllAsync(cancellationToken);

    public Task<UserProfileDto?> GetByUserIdAsync(string userId, CancellationToken cancellationToken = default)
        => repository.GetByUserIdAsync(userId, cancellationToken);

    public async Task SaveAsync(SaveUserProfileRequest request, CancellationToken cancellationToken = default)
    {
        ValidateUserId(request.UserId);
        ValidateFields(request.FullName, request.Department, request.JobTitle);

        await repository.SaveAsync(request, cancellationToken);
    }

    public async Task UpdateSelfAsync(UpdateSelfProfileRequest request, CancellationToken cancellationToken = default)
    {
        ValidateUserId(request.UserId);
        ValidateFields(request.FullName, request.Department, request.JobTitle);

        await repository.UpdateSelfAsync(request, cancellationToken);
    }

    private static void ValidateUserId(string userId)
    {
        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));
    }

    private static void ValidateFields(string fullName, string? department, string? jobTitle)
    {
        if (string.IsNullOrWhiteSpace(fullName))
            throw new ArgumentException("Full name is required.", nameof(fullName));

        if (fullName.Trim().Length > 200)
            throw new ArgumentException("Full name cannot exceed 200 characters.", nameof(fullName));

        if (department is not null && department.Trim().Length > 100)
            throw new ArgumentException("Department cannot exceed 100 characters.", nameof(department));

        if (jobTitle is not null && jobTitle.Trim().Length > 100)
            throw new ArgumentException("Job title cannot exceed 100 characters.", nameof(jobTitle));
    }
}
