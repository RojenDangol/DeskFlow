namespace DeskFlow.Application.DTOs;

public sealed record CreateTicketAttachmentRequest(
    int TicketId,
    string UploadedById,
    string FileName,
    string StoredFileName,
    string ContentType,
    long FileSizeBytes);
