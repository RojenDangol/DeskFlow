using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketLinkRepository
{
    Task<IReadOnlyList<TicketLinkDto>> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateTicketLinkRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeleteAsync(int id, string? actorId, CancellationToken cancellationToken = default);
}

public interface ITicketLinkService
{
    Task<IReadOnlyList<TicketLinkDto>> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateTicketLinkRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeleteAsync(int id, string? actorId, CancellationToken cancellationToken = default);
}
