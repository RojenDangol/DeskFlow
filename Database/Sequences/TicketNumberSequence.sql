-- Catalog copy of the object created by src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql.
-- Kept in sync with the aggregate script whenever this object is created or altered.
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
IF NOT EXISTS (SELECT 1 FROM sys.sequences WHERE name = N'TicketNumberSequence' AND schema_id = SCHEMA_ID(N'dbo'))
BEGIN
    CREATE SEQUENCE dbo.TicketNumberSequence AS INT START WITH 1 INCREMENT BY 1;
END
GO
