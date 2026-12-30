-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SlaPolicy_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.SlaPolicies
    SET IsActive = 0,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO
