using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;
using Microsoft.Data.SqlClient;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class TicketAuditRepository(IDbConnectionFactory connectionFactory) : ITicketAuditRepository
{
    public async Task<IReadOnlyList<TicketAuditEventDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<TicketAuditEventDto>(
            new CommandDefinition(
                "dbo.sp_TicketAudit_GetByTicket",
                new { TicketId = ticketId, IncludeInternal = includeInternal },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<int> CreateAsync(CreateTicketAuditEventRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@TicketId", request.TicketId);
        parameters.Add("@ActorId", request.ActorId, DbType.String);
        parameters.Add("@EventType", (byte)request.EventType);
        parameters.Add("@Title", request.Title);
        parameters.Add("@Details", request.Details, DbType.String);
        parameters.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_TicketAudit_Create",
                    parameters,
                    commandType: CommandType.StoredProcedure,
                    cancellationToken: cancellationToken));
        }
        catch (SqlException ex) when (ex.Number == 50000)
        {
            throw new InvalidOperationException(ex.Message, ex);
        }

        return parameters.Get<int>("@Id");
    }
}
