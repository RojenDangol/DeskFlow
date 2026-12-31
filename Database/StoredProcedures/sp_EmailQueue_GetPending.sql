USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_GetPending
    @BatchSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@BatchSize)
        Id,
        ToEmail,
        ToName,
        Subject,
        Body,
        IsHtml,
        Status,
        RetryCount,
        ErrorMessage,
        CreatedAtUtc,
        SentAtUtc
    FROM dbo.EmailQueue
    WHERE Status = N'Pending' OR (Status = N'Failed' AND RetryCount < 3)
    ORDER BY CreatedAtUtc ASC;
END;
GO
