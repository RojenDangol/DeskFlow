-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_Seed
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHoursSettings WHERE Id = 1)
    BEGIN
        INSERT INTO dbo.BusinessHoursSettings (Id, IsEnabled, TimeZoneId)
        VALUES (1, 1, N'UTC');
    END

    INSERT INTO dbo.BusinessHours (DayOfWeek, IsWorkingDay, StartTime, EndTime)
    SELECT v.DayOfWeek, v.IsWorkingDay, v.StartTime, v.EndTime
    FROM
    (
        VALUES
            (0, 0, CAST(NULL AS TIME(0)), CAST(NULL AS TIME(0))),
            (1, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (2, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (3, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (4, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (5, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
            (6, 0, CAST(NULL AS TIME(0)), CAST(NULL AS TIME(0)))
    ) v (DayOfWeek, IsWorkingDay, StartTime, EndTime)
    WHERE NOT EXISTS (SELECT 1 FROM dbo.BusinessHours h WHERE h.DayOfWeek = v.DayOfWeek);
END
GO