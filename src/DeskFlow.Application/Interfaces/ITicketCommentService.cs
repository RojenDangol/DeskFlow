using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketCommentService
{
    Task<IReadOnlyList<TicketCommentDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default);
    Task<TicketCommentDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateTicketCommentRequest request, bool canPostInternal, CancellationToken cancellationToken = default);
    Task<bool> DeleteAsync(int id, string userId, bool isAdmin, CancellationToken cancellationToken = default);
}
