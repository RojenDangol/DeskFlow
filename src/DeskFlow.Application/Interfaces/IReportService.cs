using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IReportService
{
    Task<IReadOnlyList<TicketReportRowDto>> GetTicketsAsync(TicketReportFilter filter, CancellationToken cancellationToken = default);
    byte[] BuildTicketsCsv(IEnumerable<TicketReportRowDto> rows);
}
