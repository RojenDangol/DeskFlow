-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_SaveDay
    @DayOfWeek    TINYINT,
    @IsWorkingDay BIT,
    @StartTime    TIME(0) = NULL,
    @EndTime      TIME(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @DayOfWeek IS NULL OR @DayOfWeek < 0 OR @DayOfWeek > 6
    BEGIN
        RAISERROR(N'Day of week must be between 0 (Sunday) and 6 (Saturday).', 16, 1);
        RETURN;
    END

    SET @IsWorkingDay = ISNULL(@IsWorkingDay, 0);

    IF @IsWorkingDay = 1
    BEGIN
        IF @StartTime IS NULL OR @EndTime IS NULL
        BEGIN
            RAISERROR(N'Working days need a start and end time.', 16, 1);
            RETURN;
        END

        IF @StartTime >= @EndTime
        BEGIN
            RAISERROR(N'End time must be after start time.', 16, 1);
            RETURN;
        END
    END
    ELSE
    BEGIN
        SET @StartTime = NULL;
        SET @EndTime = NULL;
    END

    IF EXISTS (SELECT 1 FROM dbo.BusinessHours WHERE DayOfWeek = @DayOfWeek)
    BEGIN
        UPDATE dbo.BusinessHours
        SET IsWorkingDay = @IsWorkingDay,
            StartTime = @StartTime,
            EndTime = @EndTime,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE DayOfWeek = @DayOfWeek;

        RETURN @@ROWCOUNT;
    END

    INSERT INTO dbo.BusinessHours (DayOfWeek, IsWorkingDay, StartTime, EndTime)
    VALUES (@DayOfWeek, @IsWorkingDay, @StartTime, @EndTime);

    RETURN @@ROWCOUNT;
END
GO