-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Create
    @Name                 NVARCHAR(100),
    @Priority             TINYINT,
    @FirstResponseMinutes INT,
    @ResolutionMinutes    INT,
    @IsActive             BIT = 1,
    @Id                   INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Name = @Name)
    BEGIN
        RAISERROR(N'An SLA policy with this name already exists.', 16, 1);
        RETURN;
    END

    IF @IsActive = 1 AND EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = @Priority AND IsActive = 1)
    BEGIN
        RAISERROR(N'An active SLA policy for this priority already exists.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.SlaPolicies (Name, Priority, FirstResponseMinutes, ResolutionMinutes, IsActive)
    VALUES (@Name, @Priority, @FirstResponseMinutes, @ResolutionMinutes, @IsActive);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO
