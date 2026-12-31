-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetSettings
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.BusinessHoursSettings WHERE Id = 1)
    BEGIN
        SELECT Id, IsEnabled, TimeZoneId, UpdatedAtUtc
        FROM dbo.BusinessHoursSettings
        WHERE Id = 1;
    END
    ELSE
    BEGIN
        SELECT CAST(1 AS TINYINT) AS Id,
               CAST(0 AS BIT) AS IsEnabled,
               CAST(N'UTC' AS NVARCHAR(100)) AS TimeZoneId,
               CAST(NULL AS DATETIME2(7)) AS UpdatedAtUtc;
    END
END
GO