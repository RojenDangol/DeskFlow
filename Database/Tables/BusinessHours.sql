-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF OBJECT_ID(N'dbo.BusinessHours', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHours
    (
        DayOfWeek    TINYINT      NOT NULL CONSTRAINT PK_BusinessHours PRIMARY KEY,
        IsWorkingDay BIT          NOT NULL CONSTRAINT DF_BusinessHours_IsWorkingDay DEFAULT (0),
        StartTime    TIME(0)      NULL,
        EndTime      TIME(0)      NULL,
        UpdatedAtUtc DATETIME2(7) NULL,
        CONSTRAINT CK_BusinessHours_DayOfWeek CHECK (DayOfWeek BETWEEN 0 AND 6),
        CONSTRAINT CK_BusinessHours_Window CHECK (
            (IsWorkingDay = 0 AND StartTime IS NULL AND EndTime IS NULL)
            OR (IsWorkingDay = 1 AND StartTime IS NOT NULL AND EndTime IS NOT NULL AND StartTime < EndTime)
        )
    );
END
GO