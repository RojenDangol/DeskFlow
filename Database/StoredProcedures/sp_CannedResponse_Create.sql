-- Catalog copy of dbo.sp_CannedResponse_Create
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/009_AddCannedResponses.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CannedResponse_Create
    @Title       NVARCHAR(120),
    @Body        NVARCHAR(MAX),
    @CreatedById NVARCHAR(450) = NULL,
    @Id          INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF LEN(LTRIM(RTRIM(@Title))) = 0
    BEGIN
        RAISERROR(N'Title is required.', 16, 1);
        RETURN;
    END

    IF LEN(LTRIM(RTRIM(@Body))) = 0
    BEGIN
        RAISERROR(N'Body is required.', 16, 1);
        RETURN;
    END

    INSERT INTO dbo.CannedResponses (Title, Body, IsActive, CreatedById)
    VALUES (LTRIM(RTRIM(@Title)), LTRIM(RTRIM(@Body)), 1, @CreatedById);

    SET @Id = CAST(SCOPE_IDENTITY() AS INT);
END
GO
