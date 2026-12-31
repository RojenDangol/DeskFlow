using System.Data;
using Dapper;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Infrastructure.Database;
using Microsoft.Data.SqlClient;

namespace DeskFlow.Infrastructure.Repositories;

// All database access goes through stored procedures. No inline SQL queries in C#.
public sealed class BusinessHoursRepository(IDbConnectionFactory connectionFactory) : IBusinessHoursRepository
{
    public async Task<BusinessHoursSettingsDto> GetSettingsAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var row = await connection.QuerySingleAsync<BusinessHoursSettingsDto>(
            new CommandDefinition(
                "dbo.sp_BusinessHours_GetSettings",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return row;
    }

    public async Task SaveSettingsAsync(SaveBusinessHoursSettingsRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@IsEnabled", request.IsEnabled, DbType.Boolean);
        parameters.Add("@TimeZoneId", request.TimeZoneId);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_BusinessHours_SaveSettings",
                    parameters,
                    commandType: CommandType.StoredProcedure,
                    cancellationToken: cancellationToken));
        }
        catch (SqlException ex) when (ex.Number == 50000)
        {
            throw new InvalidOperationException(ex.Message, ex);
        }
    }

    public async Task<IReadOnlyList<BusinessHoursDayDto>> GetWeekAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<BusinessHoursDayDto>(
            new CommandDefinition(
                "dbo.sp_BusinessHours_GetWeek",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task SaveWeekAsync(IReadOnlyList<BusinessHoursDayDto> days, CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        connection.Open();

        using var transaction = connection.BeginTransaction();
        try
        {
            foreach (var day in days)
            {
                var parameters = new DynamicParameters();
                parameters.Add("@DayOfWeek", (byte)day.DayOfWeek, DbType.Byte);
                parameters.Add("@IsWorkingDay", day.IsWorkingDay, DbType.Boolean);
                parameters.Add("@StartTime", day.IsWorkingDay && day.StartTime is not null ? day.StartTime.Value : null, DbType.Time);
                parameters.Add("@EndTime", day.IsWorkingDay && day.EndTime is not null ? day.EndTime.Value : null, DbType.Time);

                await connection.ExecuteAsync(
                    new CommandDefinition(
                        "dbo.sp_BusinessHours_SaveDay",
                        parameters,
                        transaction: transaction,
                        commandType: CommandType.StoredProcedure,
                        cancellationToken: cancellationToken));
            }

            transaction.Commit();
        }
        catch (SqlException ex) when (ex.Number == 50000)
        {
            transaction.Rollback();
            throw new InvalidOperationException(ex.Message, ex);
        }
    }

    public async Task<IReadOnlyList<BusinessHolidayDto>> GetHolidaysAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<BusinessHolidayDto>(
            new CommandDefinition(
                "dbo.sp_BusinessHours_GetHolidays",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<int> AddHolidayAsync(CreateBusinessHolidayRequest request, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@HolidayDate", request.HolidayDate.Date, DbType.Date);
        parameters.Add("@Name", request.Name);
        parameters.Add("@Id", dbType: DbType.Int32, direction: ParameterDirection.Output);

        using var connection = connectionFactory.CreateConnection();
        try
        {
            await connection.ExecuteAsync(
                new CommandDefinition(
                    "dbo.sp_BusinessHoliday_Create",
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

    public async Task<bool> DeleteHolidayAsync(int id, CancellationToken cancellationToken = default)
    {
        var parameters = new DynamicParameters();
        parameters.Add("@Id", id);
        parameters.Add("@ReturnValue", dbType: DbType.Int32, direction: ParameterDirection.ReturnValue);

        using var connection = connectionFactory.CreateConnection();
        await connection.ExecuteAsync(
            new CommandDefinition(
                "dbo.sp_BusinessHoliday_Delete",
                parameters,
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return parameters.Get<int>("@ReturnValue") > 0;
    }

    public async Task<IReadOnlyList<BusinessTimeZoneDto>> GetTimeZonesAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        var rows = await connection.QueryAsync<BusinessTimeZoneDto>(
            new CommandDefinition(
                "dbo.sp_BusinessHours_GetTimeZones",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));

        return rows.ToList();
    }

    public async Task<int> RecalculateOpenTicketsAsync(CancellationToken cancellationToken = default)
    {
        using var connection = connectionFactory.CreateConnection();
        return await connection.ExecuteScalarAsync<int>(
            new CommandDefinition(
                "dbo.sp_BusinessHours_RecalculateOpenTickets",
                commandType: CommandType.StoredProcedure,
                cancellationToken: cancellationToken));
    }
}
