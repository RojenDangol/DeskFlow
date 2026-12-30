using DeskFlow.Application.DTOs;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.Interfaces;

public interface ITicketService
{
    Task<IReadOnlyList<TicketDto>> GetAllAsync(CancellationToken cancellationToken = default);
    Task<IReadOnlyList<TicketDto>> GetByRequesterAsync(string requesterId, CancellationToken cancellationToken = default);
    Task<TicketDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateTicketRequest request, CancellationToken cancellationToken = default);
    Task<bool> AssignAsync(int id, string assigneeId, string? actorId, CancellationToken cancellationToken = default);
    Task<bool> ChangeStatusAsync(int id, TicketStatus status, string? actorId, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<TicketAgentDto>> GetAssignableAgentsAsync(CancellationToken cancellationToken = default);
}
