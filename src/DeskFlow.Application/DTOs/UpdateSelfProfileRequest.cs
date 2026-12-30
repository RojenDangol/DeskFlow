namespace DeskFlow.Application.DTOs;

public sealed record UpdateSelfProfileRequest(
    string UserId,
    string FullName,
    string? Department,
    string? JobTitle);
