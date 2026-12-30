using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;
using Microsoft.Data.SqlClient;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class TicketCommentRepository(IDbConnectionFactory connectionFactory) : ITicketCommentRepository
{
    public async Task<IReadOnlyList<TicketCommentDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<TicketCommentDto>(
            new CommandDefinition(
                "dbo.sp_TicketComment_GetByTicket",
                new { TicketId = ticketId, IncludeInternal = includeInternal },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<TicketCommentDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<TicketCommentDto>(
            new CommandDefinition(
                "dbo.sp_TicketComment_GetById",
                new { Id = id },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task<int> CreateAsync(CreateTicketCommentRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@TicketId", request.TicketId);
        parameters.Add("@AuthorId", request.AuthorId);
        parameters.Add("@Body", request.Body.Trim());
        parameters.Add("@IsInternal", request.IsInternal);
        parameters.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_TicketComment_Create",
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

    public async Task<bool> DeleteAsync(int id, string userId, bool isAdmin, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", id);
        parameters.Add("@UserId", userId);
        parameters.Add("@IsAdmin", isAdmin);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_TicketComment_Delete",
                parameters,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return parameters.Get<int>("@ReturnValue") > 0;
    }
}
