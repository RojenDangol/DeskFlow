# DeskFlow Database Catalog

Human-readable catalog of every database object in `DeskFlowDb`. Each file is a
standalone, idempotent script (it begins with `USE [DeskFlowDb]` and the required
`SET` options) so it can be reviewed or run individually in SSMS / `sqlcmd`.

The runnable, in-order setup scripts remain in
`src/DeskFlow.Infrastructure/Database/Scripts/` (`001_CreateTables.sql`,
`002_CreateStoredProcedures.sql`, `003_SeedData.sql`, plus numbered upgrade
migrations such as `004_AddTicketFirstResponse.sql`). This folder mirrors them
one object per file.

## Layout

| Folder | Contents |
|---|---|
| `Tables/` | One file per table in `DeskFlowDb` — the application tables plus the Identity/EF tables created by the `InitialIdentity` migration (`CREATE TABLE` + indexes/constraints). |
| `Sequences/` | Sequence objects (e.g. `TicketNumberSequence` used for `TKT-000001` numbers). |
| `StoredProcedures/` | One file per stored procedure (`CREATE OR ALTER PROCEDURE`). The file always holds the latest definition. |
| `Migrations/` | Migrations: EF Core Identity migrations (migration class, Designer, model snapshot and generated idempotent SQL) and mirrors of the numbered SQL upgrade scripts from `src/DeskFlow.Infrastructure/Database/Scripts/`. |

## Tables (14)

### Application tables (created by `001_CreateTables.sql`)

| Table | File |
|---|---|
| `dbo.Categories` | `Tables/Categories.sql` |
| `dbo.UserProfiles` | `Tables/UserProfiles.sql` |
| `dbo.SlaPolicies` | `Tables/SlaPolicies.sql` |
| `dbo.Tickets` | `Tables/Tickets.sql` |
| `dbo.TicketComments` | `Tables/TicketComments.sql` |
| `dbo.TicketAttachments` | `Tables/TicketAttachments.sql` |

### Identity / EF tables (created by the `InitialIdentity` EF Core migration)

These files mirror `Migrations/InitialIdentity/20261229092413_InitialIdentity.sql`
so every table in `DeskFlowDb` has a catalog file. They are not part of
`001_CreateTables.sql`; EF Core creates them when the migration is applied.

| Table | File |
|---|---|
| `dbo.AspNetUsers` | `Tables/AspNetUsers.sql` |
| `dbo.AspNetRoles` | `Tables/AspNetRoles.sql` |
| `dbo.AspNetUserRoles` | `Tables/AspNetUserRoles.sql` |
| `dbo.AspNetUserClaims` | `Tables/AspNetUserClaims.sql` |
| `dbo.AspNetRoleClaims` | `Tables/AspNetRoleClaims.sql` |
| `dbo.AspNetUserLogins` | `Tables/AspNetUserLogins.sql` |
| `dbo.AspNetUserTokens` | `Tables/AspNetUserTokens.sql` |
| `dbo.__EFMigrationsHistory` | `Tables/__EFMigrationsHistory.sql` |

## Stored procedures

| Area | Procedures |
|---|---|
| Identity | `sp_Identity_SeedRoles`, `sp_Identity_AssignRoleByEmail` |
| Category | `sp_Category_GetAll`, `sp_Category_GetById`, `sp_Category_Create`, `sp_Category_Update`, `sp_Category_Deactivate`, `sp_Category_Seed` |
| UserProfile | `sp_UserProfile_GetAll`, `sp_UserProfile_GetByUserId`, `sp_UserProfile_Save`, `sp_UserProfile_UpdateSelf` |
| SlaPolicy | `sp_SlaPolicy_GetAll`, `sp_SlaPolicy_GetById`, `sp_SlaPolicy_GetActiveByPriority`, `sp_SlaPolicy_Create`, `sp_SlaPolicy_Update`, `sp_SlaPolicy_Deactivate`, `sp_SlaPolicy_Seed` |
| Ticket | `sp_Ticket_Create`, `sp_Ticket_GetAll`, `sp_Ticket_GetById`, `sp_Ticket_GetAssignableAgents`, `sp_Ticket_Assign`, `sp_Ticket_ChangeStatus` |
| TicketComment | `sp_TicketComment_GetByTicket`, `sp_TicketComment_GetById`, `sp_TicketComment_Create`, `sp_TicketComment_Delete` |
| TicketAttachment | `sp_TicketAttachment_GetByTicket`, `sp_TicketAttachment_GetById`, `sp_TicketAttachment_Create`, `sp_TicketAttachment_Delete` |
| SlaDashboard | `sp_SlaDashboard_Get` |

> `sp_TicketComment_Create` also records `Tickets.FirstRespondedAtUtc` when an
> Administrator or Agent posts the first public reply on a ticket (internal notes
> do not count). That timestamp feeds the SLA dashboard and breach reporting.

## Migrations

| Migration | Kind | Folder |
|---|---|---|
| `20261229092413_InitialIdentity` | EF Core (Identity schema) | `Migrations/InitialIdentity/` |
| `004_AddTicketFirstResponse` | SQL (adds `Tickets.FirstRespondedAtUtc` + backfill) | `Migrations/AddTicketFirstResponse/` |

## Convention (keep in sync)

Whenever a database object is created or altered going forward:

1. **New table** — append it to `src/DeskFlow.Infrastructure/Database/Scripts/001_CreateTables.sql`
   and add `Database/Tables/<TableName>.sql` with the same definition.
   New sequences go to `Database/Sequences/`.
2. **New or altered stored procedure** — update/add it in
   `src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql`
   (using `CREATE OR ALTER PROCEDURE`) and update `Database/StoredProcedures/<proc_name>.sql`
   with the full latest definition.
3. **Schema change to an existing table** (or any upgrade that must run on a live
   database) — add an ordered, idempotent script to
   `src/DeskFlow.Infrastructure/Database/Scripts/NNN_<Name>.sql` (next number after
   `003`), update `001_CreateTables.sql` so fresh installs get the same shape, and
   mirror the migration script into `Database/Migrations/<Name>/`. On an existing
   database run the migration first, then re-run `002_CreateStoredProcedures.sql`.
   A fresh install only needs `001`, `002` and `003` (the numbered upgrade scripts
   are no-ops once `001` already contains the change, but stay safe to run).
4. **New EF Core migration** (Identity schema) — keep the EF files under
   `src/DeskFlow.Infrastructure/Data/Migrations/`, copy the migration `.cs`,
   `.Designer.cs`, and `ApplicationDbContextModelSnapshot.cs` into
   `Database/Migrations/<MigrationName>/`, and regenerate the idempotent SQL script:

   ```powershell
   dotnet ef migrations script --idempotent --project src/DeskFlow.Infrastructure --startup-project src/DeskFlow.Web --output "Database/Migrations/<MigrationName>/<MigrationId>_<Name>.sql"
   ```

   If the migration creates or alters tables, add/update their matching files in
   `Database/Tables/` as well, so every table in the database has a catalog file.

Seed data stays in `src/DeskFlow.Infrastructure/Database/Scripts/003_SeedData.sql`
(calls `sp_Identity_SeedRoles`, `sp_Category_Seed`, `sp_SlaPolicy_Seed`).

## Rebuilding an empty database from the catalog files

Each `Tables/*.sql` file is idempotent, but foreign keys require parent tables first.
Run them in this order (each file starts with `USE [DeskFlowDb]`):

1. `Tables/AspNetRoles.sql`
2. `Tables/AspNetUsers.sql`
3. `Tables/AspNetRoleClaims.sql`
4. `Tables/AspNetUserClaims.sql`
5. `Tables/AspNetUserLogins.sql`
6. `Tables/AspNetUserRoles.sql`
7. `Tables/AspNetUserTokens.sql`
8. `Tables/__EFMigrationsHistory.sql`
9. `Tables/Categories.sql`
10. `Tables/UserProfiles.sql`
11. `Tables/SlaPolicies.sql`
12. `Sequences/TicketNumberSequence.sql`
13. `Tables/Tickets.sql`
14. `Tables/TicketComments.sql`
15. `Tables/TicketAttachments.sql`

Then run all files in `StoredProcedures/` (any order), and finally
`src/DeskFlow.Infrastructure/Database/Scripts/003_SeedData.sql`.
(`Scripts/004_AddTicketFirstResponse.sql` is a no-op on a database built this way,
because `Tables/Tickets.sql` already includes `FirstRespondedAtUtc`.)

## Upgrading an existing database

After pulling schema changes, run the new numbered scripts in
`src/DeskFlow.Infrastructure/Database/Scripts/` in order, then re-run
`002_CreateStoredProcedures.sql` so the stored procedures match the catalog:

```powershell
sqlcmd -S "<server>" -U sa -P "<password>" -d DeskFlowDb -I -C -b -i src/DeskFlow.Infrastructure/Database/Scripts/004_AddTicketFirstResponse.sql
sqlcmd -S "<server>" -U sa -P "<password>" -d DeskFlowDb -I -C -b -i src/DeskFlow.Infrastructure/Database/Scripts/002_CreateStoredProcedures.sql
```

Note: this `Database/` folder is documentation/catalog only; it is not part of the
.NET solution build. The application itself never runs SQL from C# — all data
access goes through the stored procedures.
