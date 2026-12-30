-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Identity_AssignRoleByEmail
    @Email    NVARCHAR(256),
    @RoleName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @UserId   NVARCHAR(450);
    DECLARE @RoleId   NVARCHAR(450);
    DECLARE @NormalizedEmail NVARCHAR(256) = UPPER(@Email);
    DECLARE @NormalizedRoleName NVARCHAR(256) = UPPER(@RoleName);

    SELECT @UserId = Id FROM dbo.AspNetUsers WHERE NormalizedEmail = @NormalizedEmail;
    SELECT @RoleId = Id FROM dbo.AspNetRoles WHERE NormalizedName = @NormalizedRoleName;

    IF @UserId IS NULL OR @RoleId IS NULL
    BEGIN
        RAISERROR(N'User or role was not found.', 16, 1);
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.AspNetUserRoles WHERE UserId = @UserId AND RoleId = @RoleId)
        INSERT INTO dbo.AspNetUserRoles (UserId, RoleId)
        VALUES (@UserId, @RoleId);
END
GO
