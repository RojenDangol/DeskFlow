namespace DeskFlow.Application.DTOs;

public sealed record UpdateCategoryRequest(int Id, string Name, string? Description, bool IsActive);
