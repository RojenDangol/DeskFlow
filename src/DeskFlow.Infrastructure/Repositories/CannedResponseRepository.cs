using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class CannedResponseRepository(IDbConnectionFactory connectionFactory) : ICannedResponseRepository
{
    public async Task<IReadOnlyList<CannedResponseDto>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<CannedResponseDto>(
            new CommandDefinition("dbo.sp_CannedResponse_GetAll", commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task<IReadOnlyList<CannedResponseDto>> GetActiveAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<CannedResponseDto>(
            new CommandDefinition("dbo.sp_CannedResponse_GetActive", commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task<CannedResponseDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<CannedResponseDto>(
            new CommandDefinition("dbo.sp_CannedResponse_GetById", new { Id = id }, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
    }

    public async Task<int> CreateAsync(CreateCannedResponseRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Title", request.Title);
        parameters.Add("@Body", request.Body);
        parameters.Add("@CreatedById", request.CreatedById, DbType.String);
        parameters.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition("dbo.sp_CannedResponse_Create", parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return parameters.Get<int>("@Id");
    }

    public async Task<bool> UpdateAsync(UpdateCannedResponseRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", request.Id);
        parameters.Add("@Title", request.Title);
        parameters.Add("@Body", request.Body);
        parameters.Add("@IsActive", request.IsActive);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition("dbo.sp_CannedResponse_Update", parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return parameters.Get<int>("@ReturnValue") > 0;
    }

    public async Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", id);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition("dbo.sp_CannedResponse_Deactivate", parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return parameters.Get<int>("@ReturnValue") > 0;
    }
}
