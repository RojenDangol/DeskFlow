namespace DeskFlow.Application.DTOs;

public sealed class CannedResponseDto
{
    public int Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Body { get; set; } = string.Empty;
    public bool IsActive { get; set; }
    public string? CreatedById { get; set; }
    public string? CreatedByName { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? UpdatedAtUtc { get; set; }
}

public sealed record CreateCannedResponseRequest(string Title, string Body, string? CreatedById);
public sealed record UpdateCannedResponseRequest(int Id, string Title, string Body, bool IsActive);
