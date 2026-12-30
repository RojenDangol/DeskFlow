using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class SlaDashboardRepository(IDbConnectionFactory connectionFactory) : ISlaDashboardRepository
{
    // Open tickets are flagged as "due soon" when a target falls within this window.
    private const int AtRiskMinutes = 60;

    public async Task<SlaDashboardDto> GetDashboardAsync(int? days, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Days", days, DbType.Int32);
        parameters.Add("@AtRiskMinutes", AtRiskMinutes, DbType.Int32);

        using var connection = connectionFactory.CreateConnection();
        using var grid = await connection.QueryMultipleAsync(
            new CommandDefinition(
                "dbo.sp_SlaDashboard_Get",
                parameters,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        // Result sets are read in the order the stored procedure returns them.
        return new SlaDashboardDto
        {
            Summary = await grid.ReadSingleAsync<SlaDashboardSummaryDto>(),
            ByPriority = (await grid.ReadAsync<SlaPriorityBreakdownDto>()).ToList(),
            ByPolicy = (await grid.ReadAsync<SlaPolicyBreakdownDto>()).ToList(),
            Attention = (await grid.ReadAsync<SlaAttentionTicketDto>()).ToList(),
            RecentBreaches = (await grid.ReadAsync<SlaBreachDto>()).ToList()
        };
    }
}
