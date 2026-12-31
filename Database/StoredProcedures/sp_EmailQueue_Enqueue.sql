USE [DeskFlowDb];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_EmailQueue_Enqueue
    @ToEmail        NVARCHAR(256),
    @ToName         NVARCHAR(150) = NULL,
    @Subject        NVARCHAR(300),
    @Body           NVARCHAR(MAX),
    @IsHtml         BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.EmailQueue (ToEmail, ToName, Subject, Body, IsHtml, Status, CreatedAtUtc)
    VALUES (@ToEmail, @ToName, @Subject, @Body, @IsHtml, N'Pending', SYSUTCDATETIME());
    
    SELECT SCOPE_IDENTITY() AS Id;
END;
GO
