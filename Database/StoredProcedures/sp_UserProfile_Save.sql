-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_UserProfile_Save
    @UserId     NVARCHAR(450),
    @FullName   NVARCHAR(200),
    @Department NVARCHAR(100) = NULL,
    @JobTitle   NVARCHAR(100) = NULL,
    @IsActive   BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @UserId)
    BEGIN
        RAISERROR(N'User was not found.', 16, 1);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.UserProfiles WHERE UserId = @UserId)
    BEGIN
        UPDATE dbo.UserProfiles
        SET FullName = @FullName,
            Department = @Department,
            JobTitle = @JobTitle,
            IsActive = @IsActive,
            UpdatedAtUtc = SYSUTCDATETIME()
        WHERE UserId = @UserId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.UserProfiles (UserId, FullName, Department, JobTitle, IsActive)
        VALUES (@UserId, @FullName, @Department, @JobTitle, @IsActive);
    END
END
GO
