using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;
using Microsoft.Data.SqlClient;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class TicketRepository(IDbConnectionFactory connectionFactory) : ITicketRepository
{
    public async Task<IReadOnlyList<TicketDto>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@RequesterId", null, DbType.String);
        parameters.Add("@Status", null, DbType.Byte);

        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<TicketDto>(
            new CommandDefinition(
                "dbo.sp_Ticket_GetAll",
                parameters,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<IReadOnlyList<TicketDto>> GetByRequesterAsync(string requesterId, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@RequesterId", requesterId);
        parameters.Add("@Status", null, DbType.Byte);

        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<TicketDto>(
            new CommandDefinition(
                "dbo.sp_Ticket_GetAll",
                parameters,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<TicketDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<TicketDto>(
            new CommandDefinition(
                "dbo.sp_Ticket_GetById",
                new { Id = id },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task<int> CreateAsync(CreateTicketRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Subject", request.Subject.Trim());
        parameters.Add("@Description", request.Description.Trim());
        parameters.Add("@Priority", (byte)request.Priority);
        parameters.Add("@CategoryId", request.CategoryId, DbType.Int32);
        parameters.Add("@RequesterId", request.RequesterId);
        parameters.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_Ticket_Create",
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

    public async Task<bool> AssignAsync(int id, string assigneeId, string? actorId, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", id);
        parameters.Add("@AssigneeId", assigneeId);
        parameters.Add("@ActorId", actorId, DbType.String);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_Ticket_Assign",
                    parameters,
                    commandType: CommandType.StoredProcedure,
                    cancellationToken: cancellationToken));
        }
        catch (SqlException ex) when (ex.Number == 50000)
        {
            throw new InvalidOperationException(ex.Message, ex);
        }

        return parameters.Get<int>("@ReturnValue") > 0;
    }

    public async Task<bool> ChangeStatusAsync(int id, int status, string? actorId, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", id);
        parameters.Add("@Status", (byte)status);
        parameters.Add("@ActorId", actorId, DbType.String);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_Ticket_ChangeStatus",
                    parameters,
                    commandType: CommandType.StoredProcedure,
                    cancellationToken: cancellationToken));
        }
        catch (SqlException ex) when (ex.Number == 50000)
        {
            throw new InvalidOperationException(ex.Message, ex);
        }

        return parameters.Get<int>("@ReturnValue") > 0;
    }

    public async Task<IReadOnlyList<TicketAgentDto>> GetAssignableAgentsAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<TicketAgentDto>(
            new CommandDefinition(
                "dbo.sp_Ticket_GetAssignableAgents",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }
}
