-- ============================================================================
-- 006_AddBusinessHours.sql
--
-- Adds the business-hours calendar used to calculate SLA deadlines:
--   dbo.BusinessHoursSettings  single row: enabled flag + time zone
--   dbo.BusinessHours          7 rows (0 = Sunday .. 6 = Saturday)
--   dbo.BusinessHolidays       full days when SLA clocks pause
-- Also seeds the default calendar (Mon-Fri 09:00-17:00, UTC, enabled).
-- Safe to run more than once; on a database created from the current
-- 001_CreateTables.sql it only tops up missing seed rows.
-- ============================================================================
USE [DeskFlowDb];
GO

SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO

IF OBJECT_ID(N'dbo.BusinessHoursSettings', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHoursSettings
    (
        Id           TINYINT       NOT NULL CONSTRAINT PK_BusinessHoursSettings PRIMARY KEY,
        IsEnabled    BIT           NOT NULL CONSTRAINT DF_BusinessHoursSettings_IsEnabled DEFAULT (1),
        TimeZoneId   NVARCHAR(100) NOT NULL CONSTRAINT DF_BusinessHoursSettings_TimeZoneId DEFAULT (N'UTC'),
        UpdatedAtUtc DATETIME2(7)  NULL,
        CONSTRAINT CK_BusinessHoursSettings_SingleRow CHECK (Id = 1)
    );
END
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

IF OBJECT_ID(N'dbo.BusinessHolidays', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BusinessHolidays
    (
        Id           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BusinessHolidays PRIMARY KEY,
        HolidayDate  DATE              NOT NULL,
        Name         NVARCHAR(120)     NOT NULL,
        CreatedAtUtc DATETIME2(7)      NOT NULL CONSTRAINT DF_BusinessHolidays_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT CK_BusinessHolidays_Name CHECK (LEN(LTRIM(RTRIM(Name))) > 0)
    );

    CREATE UNIQUE INDEX UX_BusinessHolidays_HolidayDate ON dbo.BusinessHolidays (HolidayDate);
END
GO

-- Defaults: enabled calendar, Mon-Fri 09:00-17:00 in UTC.
IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHoursSettings WHERE Id = 1)
BEGIN
    INSERT INTO dbo.BusinessHoursSettings (Id, IsEnabled, TimeZoneId)
    VALUES (1, 1, N'UTC');
END
GO

INSERT INTO dbo.BusinessHours (DayOfWeek, IsWorkingDay, StartTime, EndTime)
SELECT v.DayOfWeek, v.IsWorkingDay, v.StartTime, v.EndTime
FROM
(
    VALUES
        (0, 0, CAST(NULL AS TIME(0)), CAST(NULL AS TIME(0))),
        (1, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
        (2, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
        (3, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
        (4, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
        (5, 1, CAST('09:00' AS TIME(0)), CAST('17:00' AS TIME(0))),
        (6, 0, CAST(NULL AS TIME(0)), CAST(NULL AS TIME(0)))
) v (DayOfWeek, IsWorkingDay, StartTime, EndTime)
WHERE NOT EXISTS (SELECT 1 FROM dbo.BusinessHours h WHERE h.DayOfWeek = v.DayOfWeek);
GO
