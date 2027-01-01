using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;
using Microsoft.Data.SqlClient;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class TicketSatisfactionRepository(IDbConnectionFactory connectionFactory) : ITicketSatisfactionRepository
{
    public async Task<TicketSatisfactionDto?> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<TicketSatisfactionDto>(
            new CommandDefinition(
                "dbo.sp_TicketSatisfaction_GetByTicket",
                new { TicketId = ticketId },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task<int> CreateAsync(SubmitTicketSatisfactionRequest request, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@TicketId", request.TicketId);
        p.Add("@RequesterId", request.RequesterId);
        p.Add("@Rating", request.Rating, DbType.Byte);
        p.Add("@Comment", request.Comment, DbType.String);
        p.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_TicketSatisfaction_Create",
                    p,
                    commandType: CommandType.StoredProcedure,
                    cancellationToken: cancellationToken));
        }
        catch (SqlException ex) when (ex.Number == 50000)
        {
            throw new InvalidOperationException(ex.Message, ex);
        }

        return p.Get<int>("@Id");
    }
}
