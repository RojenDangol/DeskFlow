-- Catalog copy of dbo.AssignmentRules
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.AssignmentRules', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AssignmentRules
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_AssignmentRules PRIMARY KEY,
        Name         NVARCHAR(120)     NOT NULL,
        CategoryId   INT               NULL,
        Priority     TINYINT           NULL,
        AssigneeId   NVARCHAR(450)     NOT NULL,
        SortOrder    INT               NOT NULL CONSTRAINT DF_AssignmentRules_SortOrder DEFAULT (100),
        IsActive     BIT               NOT NULL CONSTRAINT DF_AssignmentRules_IsActive DEFAULT (1),
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_AssignmentRules_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc DATETIME2(7)      NULL,
        CONSTRAINT FK_AssignmentRules_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_AssignmentRules_Assignee FOREIGN KEY (AssigneeId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_AssignmentRules_Name CHECK (LEN(LTRIM(RTRIM(Name))) > 0),
        CONSTRAINT CK_AssignmentRules_Priority CHECK (Priority IS NULL OR Priority BETWEEN 1 AND 4),
        CONSTRAINT CK_AssignmentRules_SortOrder CHECK (SortOrder >= 0)
    );

    CREATE INDEX IX_AssignmentRules_Active_Order ON dbo.AssignmentRules (IsActive, SortOrder, Id);
    CREATE INDEX IX_AssignmentRules_Category_Priority ON dbo.AssignmentRules (CategoryId, Priority);
END
GO
