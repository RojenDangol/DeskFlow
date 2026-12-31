-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BusinessHours_SaveSettings
    @IsEnabled  BIT,
    @TimeZoneId NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SET @TimeZoneId = LTRIM(RTRIM(ISNULL(@TimeZoneId, N'')));

    IF @TimeZoneId = N''
    BEGIN
        RAISERROR(N'A time zone is required.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM sys.time_zone_info WHERE name = @TimeZoneId)
    BEGIN
        RAISERROR(N'Unknown time zone.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.BusinessHoursSettings WHERE Id = 1)
    BEGIN
        INSERT INTO dbo.BusinessHoursSettings (Id, IsEnabled, TimeZoneId, UpdatedAtUtc)
        VALUES (1, ISNULL(@IsEnabled, 0), @TimeZoneId, SYSUTCDATETIME());
    END
    ELSE
    BEGIN
        UPDATE dbo.BusinessHoursSettings
        SET IsEnabled = ISNULL(@IsEnabled, 0),
            TimeZoneId = @TimeZoneId,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE Id = 1;
    END
END
GO