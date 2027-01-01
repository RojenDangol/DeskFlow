using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketSatisfactionService
{
    Task<TicketSatisfactionDto?> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default);
    Task<int> SubmitAsync(SubmitTicketSatisfactionRequest request, CancellationToken cancellationToken = default);
}
