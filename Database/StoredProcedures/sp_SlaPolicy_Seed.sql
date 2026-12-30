-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Seed
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 1)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'Low Priority SLA', 1, 480, 2880, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 2)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'Medium Priority SLA', 2, 240, 1440, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 3)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'High Priority SLA', 3, 60, 480, 1);

    IF NOT EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = 4)
        INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
        VALUES (N'Critical Priority SLA', 4, 15, 240, 1);
END
GO
