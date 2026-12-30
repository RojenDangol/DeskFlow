using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class UserProfileRepository(IDbConnectionFactory connectionFactory) : IUserProfileRepository
{
    public async Task<IReadOnlyList<UserProfileDto>> GetAllAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<UserProfileDto>(
            new CommandDefinition(
                "dbo.sp_UserProfile_GetAll",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<UserProfileDto?> GetByUserIdAsync(string userId, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<UserProfileDto>(
            new CommandDefinition(
                "dbo.sp_UserProfile_GetByUserId",
                new { UserId = userId },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task SaveAsync(SaveUserProfileRequest request, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_UserProfile_Save",
                new
                {
                    UserId = request.UserId,
                    FullName = request.FullName.Trim(),
                    Department = request.Department?.Trim(),
                    JobTitle = request.JobTitle?.Trim(),
                    IsActive = request.IsActive
                },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }

    public async Task UpdateSelfAsync(UpdateSelfProfileRequest request, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_UserProfile_UpdateSelf",
                new
                {
                    UserId = request.UserId,
                    FullName = request.FullName.Trim(),
                    Department = request.Department?.Trim(),
                    JobTitle = request.JobTitle?.Trim()
                },
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }
}
