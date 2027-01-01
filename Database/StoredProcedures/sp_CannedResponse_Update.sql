-- Catalog copy of dbo.sp_CannedResponse_Update
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/009_AddCannedResponses.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Update
    @Id       INT,
    @Title    NVARCHAR(120),
    @Body     NVARCHAR(MAX),
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN 0;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN 0;
    END

    UPDATE dbo.CannedResponses
    SET Title = LTRIM(RTRIM(@Title)),
        Body = LTRIM(RTRIM(@Body)),
        IsActive = @IsActive,
        UpdatedAtUtc = SYSUTCDATETIME()
    WHERE Id = @Id;

    RETURN @@ROWCOUNT;
END
GO
