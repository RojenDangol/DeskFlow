-- Catalog copy of dbo.sp_CannedResponse_Deactivate
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/009_AddCannedResponses.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Deactivate
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.CannedResponses
    SET IsActive = 0,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO
