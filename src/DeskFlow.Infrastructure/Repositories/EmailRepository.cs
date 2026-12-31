using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;

namespace DeskFlow.Infrastructure.Repositories;

public sealed class EmailRepository(IDbConnectionFactory connectionFactory) : IEmailRepository
{
    public async Task<EmailSettingsDto> GetSettingsAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<EmailSettingsDto>(
            new CommandDefinition(
                "dbo.sp_EmailSettings_Get",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken)) 
            ?? new EmailSettingsDto();
    }

    public async Task SaveSettingsAsync(SaveEmailSettingsRequest request, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_EmailSettings_Save",
                request,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task<EmailPreferencesDto> GetPreferencesAsync(string userId, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<EmailPreferencesDto>(
            new CommandDefinition(
                "dbo.sp_EmailPreferences_Get",
                new { UserId = userId },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task SavePreferencesAsync(SaveEmailPreferencesRequest request, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_EmailPreferences_Save",
                request,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task<int> EnqueueAsync(EnqueueEmailRequest request, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleAsync<int>(
            new CommandDefinition(
                "dbo.sp_EmailQueue_Enqueue",
                request,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task<IReadOnlyList<EmailQueueItemDto>> GetPendingAsync(int batchSize = 20, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<EmailQueueItemDto>(
            new CommandDefinition(
                "dbo.sp_EmailQueue_GetPending",
                new { BatchSize = batchSize },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
        return rows.ToList();
    }

    public async Task MarkSentAsync(int id, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_EmailQueue_MarkSent",
                new { Id = id },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task MarkFailedAsync(int id, string errorMessage, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_EmailQueue_MarkFailed",
                new { Id = id, ErrorMessage = errorMessage },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }
}
