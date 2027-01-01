using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class AssignmentRuleRepository(IDbConnectionFactory connectionFactory) : IAssignmentRuleRepository
{
    public async Task<IReadOnlyList<AssignmentRuleDto>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<AssignmentRuleDto>(
            new CommandDefinition("dbo.sp_AssignmentRule_GetAll", commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task<AssignmentRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<AssignmentRuleDto>(
            new CommandDefinition("dbo.sp_AssignmentRule_GetById", new { Id = id }, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
    }

    public async Task<int> CreateAsync(SaveAssignmentRuleRequest request, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@Name", request.Name);
        p.Add("@CategoryId", request.CategoryId, DbType.Int32);
        p.Add("@Priority", request.Priority, DbType.Byte);
        p.Add("@AssigneeId", request.AssigneeId);
        p.Add("@SortOrder", request.SortOrder);
        p.Add("@IsActive", request.IsActive);
        p.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(new CommandDefinition("dbo.sp_AssignmentRule_Create", p, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return p.Get<int>("@Id");
    }

    public async Task<bool> UpdateAsync(SaveAssignmentRuleRequest request, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@Id", request.Id);
        p.Add("@Name", request.Name);
        p.Add("@CategoryId", request.CategoryId, DbType.Int32);
        p.Add("@Priority", request.Priority, DbType.Byte);
        p.Add("@AssigneeId", request.AssigneeId);
        p.Add("@SortOrder", request.SortOrder);
        p.Add("@IsActive", request.IsActive);
        p.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(new CommandDefinition("dbo.sp_AssignmentRule_Update", p, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return p.Get<int>("@ReturnValue") > 0;
    }

    public async Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@Id", id);
        p.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(new CommandDefinition("dbo.sp_AssignmentRule_Deactivate", p, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return p.Get<int>("@ReturnValue") > 0;
    }

    public async Task<string?> FindAssigneeAsync(int? categoryId, byte priority, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.ExecuteScalarAsync<string?>(
            new CommandDefinition("dbo.sp_AssignmentRule_FindMatch", new { CategoryId = categoryId, Priority = priority }, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
    }
}

public sealed class EscalationRuleRepository(IDbConnectionFactory connectionFactory) : IEscalationRuleRepository
{
    public async Task<IReadOnlyList<EscalationRuleDto>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<EscalationRuleDto>(
            new CommandDefinition("dbo.sp_EscalationRule_GetAll", commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task<EscalationRuleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<EscalationRuleDto>(
            new CommandDefinition("dbo.sp_EscalationRule_GetById", new { Id = id }, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
    }

    public async Task<int> CreateAsync(SaveEscalationRuleRequest request, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@Name", request.Name);
        p.Add("@TriggerType", request.TriggerType);
        p.Add("@SlaTarget", request.SlaTarget);
        p.Add("@CategoryId", request.CategoryId, DbType.Int32);
        p.Add("@Priority", request.Priority, DbType.Byte);
        p.Add("@AssignToUserId", request.AssignToUserId);
        p.Add("@SetPriority", request.SetPriority, DbType.Byte);
        p.Add("@IsActive", request.IsActive);
        p.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(new CommandDefinition("dbo.sp_EscalationRule_Create", p, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return p.Get<int>("@Id");
    }

    public async Task<bool> UpdateAsync(SaveEscalationRuleRequest request, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@Id", request.Id);
        p.Add("@Name", request.Name);
        p.Add("@TriggerType", request.TriggerType);
        p.Add("@SlaTarget", request.SlaTarget);
        p.Add("@CategoryId", request.CategoryId, DbType.Int32);
        p.Add("@Priority", request.Priority, DbType.Byte);
        p.Add("@AssignToUserId", request.AssignToUserId);
        p.Add("@SetPriority", request.SetPriority, DbType.Byte);
        p.Add("@IsActive", request.IsActive);
        p.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(new CommandDefinition("dbo.sp_EscalationRule_Update", p, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return p.Get<int>("@ReturnValue") > 0;
    }

    public async Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        var p = new DynamicParameters();
        p.Add("@Id", id);
        p.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(new CommandDefinition("dbo.sp_EscalationRule_Deactivate", p, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return p.Get<int>("@ReturnValue") > 0;
    }

    public async Task<int> RunAsync(int atRiskMinutes, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var result = await connection.ExecuteScalarAsync<int?>(
            new CommandDefinition("dbo.sp_Escalation_Run", new { AtRiskMinutes = atRiskMinutes }, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return result ?? 0;
    }
}
