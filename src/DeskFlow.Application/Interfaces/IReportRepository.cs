using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IReportRepository
{
    Task<IReadOnlyList<TicketReportRowDto>> GetTicketsAsync(TicketReportFilter filter, CancellationToken cancellationToken = default);
}
