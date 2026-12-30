using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketAttachmentService
{
    Task<IReadOnlyList<TicketAttachmentDto>> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default);
    Task<TicketAttachmentDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> UploadAsync(
        int ticketId,
        string uploadedById,
        string fileName,
        string? contentType,
        long fileSizeBytes,
        Stream content,
        CancellationToken cancellationToken = default);
    Task<bool> DeleteAsync(int id, CancellationToken cancellationToken = default);
}
