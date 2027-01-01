using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;
using Microsoft.Data.SqlClient;

namespace DeskFlow.Infrastructure.Repositories;

public sealed class TicketLinkRepository(IDbConnectionFactory connectionFactory) : ITicketLinkRepository
{
    public async Task<IReadOnlyList<TicketLinkDto>> GetByTicketAsync(int ticketId, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<TicketLinkDto>(
            new CommandDefinition(
                "dbo.sp_TicketLink_GetByTicket",
                new { TicketId = ticketId },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task<int> CreateAsync(CreateTicketLinkRequest request, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@SourceTicketId", request.SourceTicketId);
        p.Add("@TargetTicketId", request.TargetTicketId);
        p.Add("@LinkType", request.LinkType, DbType.Byte);
        p.Add("@CreatedById", request.CreatedById, DbType.String);
        p.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_TicketLink_Create",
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

    public async Task<bool> DeleteAsync(int id, string? actorId, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@Id", id);
        p.Add("@ActorId", actorId, DbType.String);
        p.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_TicketLink_Delete",
                    p,
                    commandType: CommandType.StoredProcedure,
                    cancellationToken: cancellationToken));
        }
        catch (SqlException ex) when (ex.Number == 50000)
        {
            throw new InvalidOperationException(ex.Message, ex);
        }

        return p.Get<int>("@ReturnValue") > 0;
    }
}
