-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetTimeZones
AS
BEGIN
    SET NOCOUNT ON;

    SELECT name AS TimeZoneId, current_utc_offset AS UtcOffset
    FROM sys.time_zone_info
    ORDER BY name;
END
GO