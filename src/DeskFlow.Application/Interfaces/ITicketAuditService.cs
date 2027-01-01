using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ITicketAuditService
{
    Task<IReadOnlyList<TicketAuditEventDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default);
    Task LogAsync(CreateTicketAuditEventRequest request, CancellationToken cancellationToken = default);
}
