using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketSatisfactionRepository
{
    Task<TicketSatisfactionDto?> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(SubmitTicketSatisfactionRequest request, CancellationToken cancellationToken = default);
}
