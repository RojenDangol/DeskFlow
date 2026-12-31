-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_GetHolidays
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, HolidayDate, Name, CreatedAtUtc
    FROM dbo.BusinessHolidays
    ORDER BY HolidayDate, Id;
END
GO