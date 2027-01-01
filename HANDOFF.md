# DeskFlow - Agent Handoff (read this first)

> Purpose: minimal context for the next model/session to continue DeskFlow without re-scanning the whole repo.
> Last updated: 2027-01-01. Current worktree is **dirty** (uncommitted changes).

## 1) Project snapshot
- **Product:** DeskFlow Helpdesk & SLA Management System (portfolio project).
- **Stack:** .NET 10, ASP.NET Core MVC, SQL Server, Dapper (`CommandType.StoredProcedure` only), ASP.NET Core Identity (EF Core for Identity schema only), Bootstrap/jQuery UI.
- **Solution:** `DeskFlow.sln`
  - `src/DeskFlow.Domain/` - entities/enums/domain rules (no deps)
  - `src/DeskFlow.Application/` - DTOs, service interfaces, business logic
  - `src/DeskFlow.Infrastructure/` - Dapper repositories, SQL scripts, Identity DbContext
  - `src/DeskFlow.Web/` - MVC controllers/views, DI (`Program.cs`), background services
  - `tests/DeskFlow.UnitTests/`, `tests/DeskFlow.IntegrationTests/`
- **DB:** `DeskFlowDb` on `URANUS-PC-13\SQLEXPRESS2022` (SQL auth/user-secrets in dev; see `src/DeskFlow.Web/appsettings.json` / user secrets key `ConnectionStrings:DefaultConnection`).
- **Repo root:** `C:\Users\rojen.dangol\Documents\Default Project` (git repo, default branch `master`).

## 2) Hard rules (do not violate)
- **No inline SQL in C#.** Every app DB call must use a stored procedure via Dapper with `CommandType.StoredProcedure`.
- Keep **root `Database/` catalog** in sync for every table/SP/migration (one object per file). Runnable scripts live in `src/DeskFlow.Infrastructure/Database/Scripts/`.
- SQL scripts under `src/DeskFlow.Infrastructure/Database/Scripts/` must remain **pure ASCII**.
- Use `sqlcmd -I` for ad-hoc SQL.
- Build **one model at a time**; after implementation/verification, wait for user to test and confirm before starting next.
- UI must match existing navbar/layout patterns and support light/dark mode.
- Prefer `C:\Users\rojen.dangol\AppData\Local\Temp\opencode` for temp files.
- **Keep this file updated:** after each completed feature/model (or any meaningful change), update `HANDOFF.md` (status, DB counts/objects, key files, migrations, gotchas, next step) so the next session can resume with minimal context.

## 3) What is already implemented
Completed models/features (in rough order): Clean Architecture + Identity/RBAC, Categories, User Profiles, SLA Policies, Core Ticket Workflow (create/assign/status), Comments (public/internal) + Attachments, SLA Dashboard, In-app Notifications, Business Hours, Email Notifications & Preferences, Audit Log / Activity Timeline, **Canned Responses / Reply Templates** (latest, code complete; needs user DB migration + confirmation).

### Email Notifications & Preferences (confirmed working)
- Outbox queue (`dbo.EmailQueue`) + `EmailDispatchWorker` (30s). Admin SMTP settings `/EmailSettings`; per-user opt-ins on `/MyProfile`. Queueing wrapped in try/catch; actors excluded from own actions.
- Migration `007_AddEmailSettingsAndPreferences.sql` applied.

### Audit Log / Activity Timeline (code complete, pending user confirmation)
- Immutable `dbo.TicketAuditLogs` + `sp_TicketAudit_Create` / `sp_TicketAudit_GetByTicket(@TicketId,@IncludeInternal)`.
- Migration `008_AddTicketAuditLogs.sql` exists (also updates ticket/comment SPs to write audit events). **May not be applied yet** (sqlcmd login failed in prior session).
- Logs: ticket created/assigned/status changed/comment/internal note added/comment/internal note deleted/attachment added/deleted. UI: `Views/Tickets/_AuditTimeline.cshtml` on ticket Details; internal-note events hidden from customers.

### Latest: Canned Responses / Reply Templates (code complete, pending user test)
- **Purpose:** reusable reply templates for Admin/Agent, insertable into ticket reply box.
- **Table:** `dbo.CannedResponses` (Title, Body, IsActive, CreatedById, CreatedAtUtc, UpdatedAtUtc). 6 SPs: `sp_CannedResponse_GetAll/GetActive/GetById/Create/Update/Deactivate`.
- **Migration:** `src/DeskFlow.Infrastructure/Database/Scripts/009_AddCannedResponses.sql` (**NOT applied yet**). Also added to `001_CreateTables.sql` and `002_CreateStoredProcedures.sql`.
- **App layer:** `Application/DTOs/CannedResponseDtos.cs`, `Interfaces/ICannedResponseRepository.cs|ICannedResponseService.cs`, `Services/CannedResponseService.cs`.
- **Infra:** `Infrastructure/Repositories/CannedResponseRepository.cs` (Dapper/SP only). DI in `Web/Program.cs`.
- **Web UI:** `Controllers/CannedResponsesController.cs` (`[Authorize(Roles="Administrator,Agent")]`), `Models/CannedResponseViewModel.cs`, `Views/CannedResponses/{Index,Create,Edit}.cshtml`.
- **Ticket integration:** `TicketsController.Details` loads active canned responses for staff; `TicketViewModels.TicketDetailsViewModel.CannedResponses`; `Views/Tickets/_Comments.cshtml` shows template picker + Insert button (staff only). Placeholders replaced client-side on insert: `{{RequesterName}}`, `{{TicketNumber}}`, `{{TicketSubject}}`, `{{AgentName}}`.
- **Nav:** Manage dropdown now visible to staff; includes `Canned responses` (staff) + admin-only items.

## 4) DB catalog status
- `Database/README.md` documents **23 tables / 66 stored procedures** (includes migrations through `009_AddCannedResponses`).
- Root catalog updated for CannedResponses table/SPs.

## 5) Build / run / quick checks
```powershell
dotnet build src/DeskFlow.Web/DeskFlow.Web.csproj
dotnet run --project src/DeskFlow.Web/DeskFlow.Web.csproj   # http://localhost:5239
```
Apply pending migrations (if not applied yet):
```powershell
sqlcmd -S "URANUS-PC-13\SQLEXPRESS2022" -d DeskFlowDb -E -C -I -i "src/DeskFlow.Infrastructure/Database/Scripts/008_AddTicketAuditLogs.sql"
sqlcmd -S "URANUS-PC-13\SQLEXPRESS2022" -d DeskFlowDb -E -C -I -i "src/DeskFlow.Infrastructure/Database/Scripts/009_AddCannedResponses.sql"
```
Ad-hoc SQL checks:
```powershell
sqlcmd -S "URANUS-PC-13\SQLEXPRESS2022" -d DeskFlowDb -E -C -I -Q "SELECT TOP 20 Id, Title, IsActive, UpdatedAtUtc FROM dbo.CannedResponses ORDER BY Id DESC;"
```

## 6) Known gotchas
- `rpswa.dswa.cache.json` lock/build issues can happen if `dotnet build` runs while the web app is running.
- Email sending is disabled until an Admin enables it in `/EmailSettings` (SMTP must be configured; Gmail needs host `smtp.gmail.com`, port `587`, SSL on, full Gmail username, and a Google App Password).
- Background dispatch is in-process (`EmailDispatchWorker`); app must be running to drain `EmailQueue`.
- Migrations 008 and 009 must be applied before running/testing those features against an existing DB. Prior session could not apply via `sqlcmd -E` (login failed) — verify DB auth/credentials.
- Audit events are logged going forward; existing tickets will not have historical backfilled events.
- `Database/README.md` migration entries point to `src/DeskFlow.Infrastructure/Database/Scripts/...` (not duplicated into `Database/Migrations/`).

## 7) Current state / next step
- **Status:** Canned Responses model implemented and `dotnet build` passes (0 errors, existing NuGet warnings only). Migrations 008/009 scripts ready but **not confirmed applied** from this session. User needs to test.
- **Next:** User tests Canned Responses (apply 009, create/edit/deactivate template under Manage -> Canned responses, open a ticket as staff, insert template, confirm placeholders filled). Also confirm Audit Log (008) if not already.
- **Good next candidates:** Knowledge Base / Help Articles, Reports & CSV Export, Auto-Assignment / Escalation Rules.
- **Before starting next model:** confirm with user; consider committing current dirty work. Follow one-model-at-a-time rule and update `Database/` catalog + README counts for any new DB objects.
- **Maintenance:** update this `HANDOFF.md` after each feature/model is completed (or whenever project state changes) so it stays the single source of resume context.
