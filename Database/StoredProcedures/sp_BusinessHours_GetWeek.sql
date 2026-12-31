-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetWeek
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        d.DayOfWeek,
        CAST(CASE WHEN h.IsWorkingDay = 1 THEN 1 ELSE 0 END AS BIT) AS IsWorkingDay,
        CASE WHEN h.IsWorkingDay = 1 THEN h.StartTime END AS StartTime,
        CASE WHEN h.IsWorkingDay = 1 THEN h.EndTime END AS EndTime
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6)) d (DayOfWeek)
    LEFT JOIN dbo.BusinessHours h ON h.DayOfWeek = d.DayOfWeek
    ORDER BY d.DayOfWeek;
END
GO