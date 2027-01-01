-- Catalog copy of dbo.EscalationRules
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.EscalationRules', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.EscalationRules
    (
        Id             INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_EscalationRules PRIMARY KEY,
        Name           NVARCHAR(120)     NOT NULL,
        TriggerType    TINYINT           NOT NULL,
        SlaTarget      TINYINT           NOT NULL,
        CategoryId     INT               NULL,
        Priority       TINYINT           NULL,
        AssignToUserId NVARCHAR(450)     NULL,
        SetPriority    TINYINT           NULL,
        IsActive       BIT               NOT NULL CONSTRAINT DF_EscalationRules_IsActive DEFAULT (1),
        CreatedAtUtc   DATETIME2(7)      NOT NULL CONSTRAINT DF_EscalationRules_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        UpdatedAtUtc   DATETIME2(7)      NULL,
        CONSTRAINT FK_EscalationRules_Category FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (Id),
        CONSTRAINT FK_EscalationRules_AssignTo FOREIGN KEY (AssignToUserId) REFERENCES dbo.AspNetUsers (Id),
        CONSTRAINT CK_EscalationRules_Name CHECK (LEN(LTRIM(RTRIM(Name))) > 0),
        CONSTRAINT CK_EscalationRules_Trigger CHECK (TriggerType IN (1, 2)),
        CONSTRAINT CK_EscalationRules_Target CHECK (SlaTarget IN (1, 2, 3)),
        CONSTRAINT CK_EscalationRules_Priority CHECK (Priority IS NULL OR Priority BETWEEN 1 AND 4),
        CONSTRAINT CK_EscalationRules_SetPriority CHECK (SetPriority IS NULL OR SetPriority BETWEEN 1 AND 4),
        CONSTRAINT CK_EscalationRules_Action CHECK (AssignToUserId IS NOT NULL OR SetPriority IS NOT NULL)
    );

    CREATE INDEX IX_EscalationRules_Active ON dbo.EscalationRules (IsActive, TriggerType, SlaTarget);
END
GO
