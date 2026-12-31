USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_MarkFailed
    @Id             INT,
    @ErrorMessage   NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.EmailQueue
    SET Status = N'Failed',
        RetryCount = RetryCount + 1,
        ErrorMessage = @ErrorMessage
    WHERE Id = @Id;
END;
GO
