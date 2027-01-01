using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class ReportRepository(IDbConnectionFactory connectionFactory) : IReportRepository
{
    public async Task<IReadOnlyList<TicketReportRowDto>> GetTicketsAsync(TicketReportFilter filter, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(filter);
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<TicketReportRowDto>(
            new CommandDefinition(
                "dbo.sp_Report_Tickets",
                new
                {
                    FromUtc = filter.FromUtc,
                    ToUtc = filter.ToUtcExclusive,
                    Status = filter.Status,
                    Priority = filter.Priority,
                    CategoryId = filter.CategoryId,
                    AssigneeId = filter.AssigneeId,
                    Search = filter.Search
                },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }
}
