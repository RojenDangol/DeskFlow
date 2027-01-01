using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketAuditRepository
{
    Task<IReadOnlyList<TicketAuditEventDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default);
    Task<int> CreateAsync(CreateTicketAuditEventRequest request, CancellationToken cancellationToken = default);
}
