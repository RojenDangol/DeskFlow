namespace DeskFlow.Application.DTOs;

public sealed record UserProfileDto(
    string UserId,
    string? Email,
    string? FullName,
    string? Department,
    string? JobTitle,
    bool IsActive,
    DateTime? CreatedAtUtc,
    DateTime? UpdatedAtUtc,
    string? Roles);
