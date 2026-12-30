using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketAttachmentRepository
{
    Task<IReadOnlyList<TicketAttachmentDto>> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default);
    Task<TicketAttachmentDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateTicketAttachmentRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeleteAsync(int id, CancellationToken cancellationToken = default);
}
