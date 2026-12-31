USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_MarkSent
    @Id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EmailQueue
    SET Status = N'Sent',
        SentAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;
END;
GO
