-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_AddMinutes
    @StartUtc  DATETIME2(7),
    @Minutes   INT,
    @ResultUtc DATETIME2(7) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @StartUtc IS NULL
    BEGIN
        SET @ResultUtc = NULL;
        RETURN;
    END

    IF @Minutes IS NULL OR @Minutes <= 0
    BEGIN
        SET @ResultUtc = @StartUtc;
        RETURN;
    END

    DECLARE @Enabled BIT = 0;
    DECLARE @TimeZoneId NVARCHAR(100) = N'UTC';

    SELECT @Enabled = IsEnabled, @TimeZoneId = TimeZoneId
    FROM dbo.BusinessHoursSettings
    WHERE Id = 1;

    IF @Enabled = 1
       AND EXISTS (SELECT 1 FROM sys.time_zone_info WHERE name = @TimeZoneId)
       AND EXISTS (SELECT 1 FROM dbo.BusinessHours WHERE IsWorkingDay = 1 AND StartTime < EndTime)
    BEGIN
        -- Anchor the UTC instant first: AT TIME ZONE on a bare datetime2 would
        -- treat it as wall time in the target zone rather than as UTC.
        DECLARE @Local DATETIME2(7) = CAST((@StartUtc AT TIME ZONE 'UTC') AT TIME ZONE @TimeZoneId AS DATETIME2(7));
        DECLARE @RemainingSeconds BIGINT = CAST(@Minutes AS BIGINT) * 60;
        DECLARE @Day DATE = CAST(@Local AS DATE);
        DECLARE @LocalDue DATETIME2(7) = NULL;
        DECLARE @IsFirstDay BIT = 1;
        DECLARE @Guard INT = 0;
        DECLARE @DayOfWeek INT;
        DECLARE @WindowStart TIME(0);
        DECLARE @WindowEnd TIME(0);
        DECLARE @OpenAt DATETIME2(7);
        DECLARE @CloseAt DATETIME2(7);
        DECLARE @Cursor DATETIME2(7);
        DECLARE @AvailableSeconds BIGINT;

        WHILE @RemainingSeconds > 0 AND @Guard < 20000
        BEGIN
            SET @Guard += 1;

            -- 1900-01-07 was a Sunday, so this is independent of DATEFIRST.
            SET @DayOfWeek = (DATEDIFF(DAY, CAST('19000107' AS DATE), @Day) % 7 + 7) % 7;
            SET @WindowStart = NULL;
            SET @WindowEnd = NULL;

            IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHolidays WHERE HolidayDate = @Day)
            BEGIN
                SELECT @WindowStart = StartTime, @WindowEnd = EndTime
                FROM dbo.BusinessHours
                WHERE DayOfWeek = @DayOfWeek
                  AND IsWorkingDay = 1
                  AND StartTime < EndTime;
            END

            IF @WindowStart IS NOT NULL AND @WindowEnd IS NOT NULL
            BEGIN
                SET @OpenAt = DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME(0)), @WindowStart), CAST(@Day AS DATETIME2(7)));
                SET @CloseAt = DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME(0)), @WindowEnd), CAST(@Day AS DATETIME2(7)));
                SET @Cursor = CASE WHEN @IsFirstDay = 1 AND @Local > @OpenAt THEN @Local ELSE @OpenAt END;

                IF @Cursor < @CloseAt
                BEGIN
                    SET @AvailableSeconds = DATEDIFF_BIG(SECOND, @Cursor, @CloseAt);

                    IF @RemainingSeconds <= @AvailableSeconds
                    BEGIN
                        SET @LocalDue = DATEADD(SECOND, CAST(@RemainingSeconds AS INT), @Cursor);
                        SET @RemainingSeconds = 0;
                        BREAK;
                    END

                    SET @RemainingSeconds -= @AvailableSeconds;
                END
            END

            SET @IsFirstDay = 0;
            SET @Day = DATEADD(DAY, 1, @Day);
        END

        IF @LocalDue IS NULL
        BEGIN
            -- Safety net only: a configured working day always terminates the loop.
            SET @LocalDue = DATEADD(SECOND, CAST(@RemainingSeconds AS INT), @Local);
        END

        SET @ResultUtc = CAST((@LocalDue AT TIME ZONE @TimeZoneId) AT TIME ZONE 'UTC' AS DATETIME2(7));
        RETURN;
    END

    SET @ResultUtc = DATEADD(MINUTE, @Minutes, @StartUtc);
END
GO