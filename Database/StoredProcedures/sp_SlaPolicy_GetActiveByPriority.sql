-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_GetActiveByPriority
    @Priority TINYINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (1) Id, Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive, CreatedAtUtc, UpdatedAtUtc
    FROM dbo.SlaPolicies
    WHERE Priority = @Priority AND IsActive = 1
    ORDER BY Id;
END
GO
