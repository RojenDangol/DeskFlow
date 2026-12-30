namespace DeskFlow.Application.DTOs;

public sealed record SaveUserProfileRequest(
    string UserId,
    string FullName,
    string? Department,
    string? JobTitle,
    bool IsActive);
