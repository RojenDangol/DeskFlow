-- Catalog copy of dbo.CannedResponses
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/009_AddCannedResponses.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.CannedResponses', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CannedResponses
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CannedResponses PRIMARY KEY,
        Title        NVARCHAR(120)     NOT NULL,
        Body         NVARCHAR(MAX)     NOT NULL,
        IsActive     BIT               NOT NULL CONSTRAINT DF_CannedResponses_IsActive DEFAULT (1),
        CreatedById  NVARCHAR(450)     NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_CannedResponses_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_CannedResponses_CreatedBy FOREIGN KEY (CreatedById) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_CannedResponses_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
        CONSTRAINT CK_CannedResponses_Body CHECK (LEN(LTRIM(RTRIM(Body))) > 0)
    );

    CREATE INDEX IX_CannedResponses_IsActive_Title ON dbo.CannedResponses (IsActive, Title);
END
GO
