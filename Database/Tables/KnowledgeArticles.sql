-- Catalog copy of dbo.KnowledgeArticles
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/010_AddKnowledgeBase.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.KnowledgeArticles', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.KnowledgeArticles
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_KnowledgeArticles PRIMARY KEY,
        Title        NVARCHAR(200)     NOT NULL,
        Summary      NVARCHAR(500)     NULL,
        Body         NVARCHAR(MAX)     NOT NULL,
        CategoryId   INT               NULL,
        Status       TINYINT           NOT NULL CONSTRAINT DF_KnowledgeArticles_Status DEFAULT (1),
        AuthorId     NVARCHAR(450)     NULL,
        PublishedAtUtc DATETIME2(7)    NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_KnowledgeArticles_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_KnowledgeArticles_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_KnowledgeArticles_Author FOREIGN KEY (AuthorId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_KnowledgeArticles_Title CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
        CONSTRAINT CK_KnowledgeArticles_Body CHECK (LEN(LTRIM(RTRIM(Body))) > 0),
        CONSTRAINT CK_KnowledgeArticles_Status CHECK (Status IN (1, 2))
    );

    CREATE INDEX IX_KnowledgeArticles_Status_PublishedAtUtc ON dbo.KnowledgeArticles (Status, PublishedAtUtc DESC, Id DESC);
    CREATE INDEX IX_KnowledgeArticles_CategoryId ON dbo.KnowledgeArticles (CategoryId);
END
GO
