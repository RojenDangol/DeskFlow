using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketCommentRepository
{
    Task<IReadOnlyList<TicketCommentDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default);
    Task<TicketCommentDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateTicketCommentRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeleteAsync(int id, string userId, bool isAdmin, CancellationToken cancellationToken = default);
}
