namespace DeskFlow.Application.DTOs;

public sealed class TicketAttachmentDto
{
    public int Id { get; set; }
    public int TicketId { get; set; }
    public string UploadedById { get; set; } = string.Empty;
    public string? UploadedByName { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string StoredFileName { get; set; } = string.Empty;
    public string ContentType { get; set; } = "application/octet-stream";
    public long FileSizeBytes { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}
