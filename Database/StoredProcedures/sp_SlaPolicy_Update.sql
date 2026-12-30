-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Update
    @Id                   INT,
    @Name                 NVARCHAR(100),
    @Priority             TINYINT,
    @FirstResponseMinutes INT,
    @ResolutionMinutes    INT,
    @IsActive             BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Name = @Name AND Id <> @Id)
    BEGIN
        RAISERROR(N'An SLA policy with this name already exists.', 16, 1);
        RETURN 0;
    END

    IF @IsActive = 1 AND EXISTS (SELECT 1 FROM dbo.SlaPolicies WHERE Priority = @Priority AND IsActive = 1 AND Id <> @Id)
    BEGIN
        RAISERROR(N'An active SLA policy for this priority already exists.', 16, 1);
        RETURN 0;
    END

    UPDATE dbo.SlaPolicies
    SET Name = @Name,
        Priority = @Priority,
        FirstResponseMinutes = @FirstResponseMinutes,
        ResolutionMinutes = @ResolutionMinutes,
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO
