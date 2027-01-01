using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;
using DeskFlow.Infrastructure.Database;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class KnowledgeArticleRepository(IDbConnectionFactory connectionFactory) : IKnowledgeArticleRepository
{
    public async Task<IReadOnlyList<KnowledgeArticleDto>> GetPublishedAsync(string? search, int? categoryId, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<KnowledgeArticleDto>(
            new CommandDefinition(
                "dbo.sp_KnowledgeArticle_GetPublished",
                new { Search = search, CategoryId = categoryId },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task<IReadOnlyList<KnowledgeArticleDto>> GetManageAsync(string? search, int? categoryId, KnowledgeArticleStatus? status, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<KnowledgeArticleDto>(
            new CommandDefinition(
                "dbo.sp_KnowledgeArticle_GetManage",
                new { Search = search, CategoryId = categoryId, Status = status.HasValue ? (byte?)status.Value : null },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task<KnowledgeArticleDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<KnowledgeArticleDto>(
            new CommandDefinition(
                "dbo.sp_KnowledgeArticle_GetById",
                new { Id = id },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task<int> CreateAsync(CreateKnowledgeArticleRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Title", request.Title);
        parameters.Add("@Summary", request.Summary, DbType.String);
        parameters.Add("@Body", request.Body);
        parameters.Add("@CategoryId", request.CategoryId, DbType.Int32);
        parameters.Add("@Status", (byte)request.Status);
        parameters.Add("@AuthorId", request.AuthorId, DbType.String);
        parameters.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition("dbo.sp_KnowledgeArticle_Create", parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return parameters.Get<int>("@Id");
    }

    public async Task<bool> UpdateAsync(UpdateKnowledgeArticleRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", request.Id);
        parameters.Add("@Title", request.Title);
        parameters.Add("@Summary", request.Summary, DbType.String);
        parameters.Add("@Body", request.Body);
        parameters.Add("@CategoryId", request.CategoryId, DbType.Int32);
        parameters.Add("@Status", (byte)request.Status);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition("dbo.sp_KnowledgeArticle_Update", parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return parameters.Get<int>("@ReturnValue") > 0;
    }

    public async Task<bool> DeleteAsync(int id, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", id);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition("dbo.sp_KnowledgeArticle_Delete", parameters, commandType: CommandType.StoredProcedure, cancellationToken: cancellationToken));
        return parameters.Get<int>("@ReturnValue") > 0;
    }
}
