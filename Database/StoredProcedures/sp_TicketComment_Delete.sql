-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TicketComment_Delete
    @Id      INT,
    @UserId  NVARCHAR(450),
    @IsAdmin BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.TicketComments
    WHERE Id = @Id
      AND (AuthorId = @UserId OR @IsAdmin = 1);

    RETURN @@ROWCOUNT;
END
GO
