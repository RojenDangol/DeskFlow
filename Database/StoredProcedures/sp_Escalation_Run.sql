-- Catalog copy of dbo.sp_Escalation_Run
-- Source of truth: src/DeskFlow.Infrastructure/Database/Scripts/012_AddAssignmentAndEscalationRules.sql
USE [DeskFlowDb];
GO
SET QUOTED_IDENTIFIER ON;
GO
SET ANSI_NULLS ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_Escalation_Run
    @AtRiskMinutes INT = 60
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Now DATETIME2(7) = SYSUTCDATETIME();
    DECLARE @AtRiskUntil DATETIME2(7) = DATEADD(MINUTE, @AtRiskMinutes, @Now);
    DECLARE @Applied INT = 0;

    DECLARE @TicketId INT, @RuleId INT, @TriggerType TINYINT, @SlaTarget TINYINT, @AssignToUserId NVARCHAR(450), @SetPriority TINYINT, @RuleName NVARCHAR(120);
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT t.Id, r.Id, r.TriggerType, r.SlaTarget, r.AssignToUserId, r.SetPriority, r.Name
        FROM dbo.Tickets t
        INNER JOIN dbo.EscalationRules r ON r.IsActive = 1
        WHERE t.ResolvedAtUtc IS NULL
          AND t.Status <> 6
          AND (r.CategoryId IS NULL OR r.CategoryId = t.CategoryId)
          AND (r.Priority IS NULL OR r.Priority = t.Priority)
          AND (
                (r.TriggerType = 2 AND r.SlaTarget = 1 AND t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc < @Now)
             OR (r.TriggerType = 2 AND r.SlaTarget = 2 AND t.ResolutionDueAtUtc < @Now)
             OR (r.TriggerType = 2 AND r.SlaTarget = 3 AND ((t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc < @Now) OR t.ResolutionDueAtUtc < @Now))
             OR (r.TriggerType = 1 AND r.SlaTarget = 1 AND t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc >= @Now AND t.FirstResponseDueAtUtc <= @AtRiskUntil)
             OR (r.TriggerType = 1 AND r.SlaTarget = 2 AND t.ResolutionDueAtUtc >= @Now AND t.ResolutionDueAtUtc <= @AtRiskUntil)
             OR (r.TriggerType = 1 AND r.SlaTarget = 3 AND ((t.FirstRespondedAtUtc IS NULL AND t.FirstResponseDueAtUtc >= @Now AND t.FirstResponseDueAtUtc <= @AtRiskUntil) OR (t.ResolutionDueAtUtc >= @Now AND t.ResolutionDueAtUtc <= @AtRiskUntil)))
          )
          AND NOT EXISTS (
                SELECT 1 FROM dbo.TicketEscalationLogs l
                WHERE l.TicketId = t.Id AND l.RuleId = r.Id AND l.TriggerType = r.TriggerType AND l.SlaTarget = r.SlaTarget
          )
        ORDER BY t.Id, r.Id;

    OPEN cur;
    FETCH NEXT FROM cur INTO @TicketId, @RuleId, @TriggerType, @SlaTarget, @AssignToUserId, @SetPriority, @RuleName;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @OldPriority TINYINT, @OldAssignee NVARCHAR(450), @TicketNumber NVARCHAR(20), @OldStatus TINYINT;
        SELECT @OldPriority = Priority, @OldAssignee = AssigneeId, @TicketNumber = TicketNumber, @OldStatus = Status
        FROM dbo.Tickets WHERE Id = @TicketId;

        IF @TicketNumber IS NOT NULL AND @OldStatus <> 6
        BEGIN
            DECLARE @DidChange BIT = 0;
            DECLARE @ActionSummary NVARCHAR(400) = N'Escalation rule "' + @RuleName + N'" applied.';
            DECLARE @Details NVARCHAR(1000) = N'Rule: ' + @RuleName;

            IF @SetPriority IS NOT NULL AND @SetPriority <> @OldPriority AND @SetPriority BETWEEN 1 AND 4
            BEGIN
                UPDATE dbo.Tickets SET Priority = @SetPriority, UpdatedAtUtc = SYSUTCDATETIME() WHERE Id = @TicketId AND Priority <> @SetPriority;
                IF @@ROWCOUNT > 0
                BEGIN
                    SET @DidChange = 1;
                    SET @Details = @Details + N'; priority escalated';
                    SET @ActionSummary = N'Priority escalated by rule "' + @RuleName + N'".';
                END
            END

            IF @AssignToUserId IS NOT NULL AND ISNULL(@OldAssignee, N'') <> @AssignToUserId
               AND EXISTS (SELECT 1 FROM dbo.AspNetUsers WHERE Id = @AssignToUserId)
            BEGIN
                DECLARE @AssignResult INT = 0;
                EXEC @AssignResult = dbo.sp_Ticket_Assign @Id = @TicketId, @AssigneeId = @AssignToUserId, @ActorId = NULL;
                IF @AssignResult > 0
                BEGIN
                    SET @DidChange = 1;
                    SET @Details = @Details + N'; assigned by escalation rule';
                    SET @ActionSummary = N'Escalated by rule "' + @RuleName + N'".';
                END
            END

            IF @DidChange = 1
            BEGIN
                INSERT INTO dbo.TicketEscalationLogs (TicketId, RuleId, TriggerType, SlaTarget, ActionSummary)
                VALUES (@TicketId, @RuleId, @TriggerType, @SlaTarget, @ActionSummary);
                SET @Applied = @Applied + 1;

                DECLARE @Title NVARCHAR(200) = N'Ticket escalated: ' + @TicketNumber;
                DECLARE @NotifType TINYINT = CASE WHEN @TriggerType = 2 THEN 6 ELSE 5 END;
                DECLARE @NotifTarget TINYINT = CASE WHEN @SlaTarget = 1 THEN 1 ELSE 2 END;
                DECLARE @Dedupe NVARCHAR(200) = N'escalation:' + CAST(@RuleId AS NVARCHAR(20)) + N':' + CAST(@TicketId AS NVARCHAR(20)) + N':' + CAST(@TriggerType AS NVARCHAR(5)) + N':' + CAST(@SlaTarget AS NVARCHAR(5));
                INSERT INTO dbo.Notifications (UserId, TicketId, Type, Title, Message, Target, DedupeKey)
                SELECT u.Id, @TicketId, @NotifType, @Title, @ActionSummary, @NotifTarget, @Dedupe
                FROM dbo.AspNetUsers u
                INNER JOIN dbo.AspNetUserRoles ur ON ur.UserId = u.Id
                INNER JOIN dbo.AspNetRoles r ON r.Id = ur.RoleId
                WHERE r.Name IN (N'Administrator', N'Agent')
                  AND NOT EXISTS (SELECT 1 FROM dbo.Notifications n WHERE n.DedupeKey = @Dedupe AND n.UserId = u.Id)
                GROUP BY u.Id;
            END
            ELSE
            BEGIN
                -- Mark seen to avoid repeated no-op attempts.
                IF NOT EXISTS (SELECT 1 FROM dbo.TicketEscalationLogs l WHERE l.TicketId = @TicketId AND l.RuleId = @RuleId AND l.TriggerType = @TriggerType AND l.SlaTarget = @SlaTarget)
                    INSERT INTO dbo.TicketEscalationLogs (TicketId, RuleId, TriggerType, SlaTarget, ActionSummary)
                    VALUES (@TicketId, @RuleId, @TriggerType, @SlaTarget, N'Rule matched but no changes were needed.');
            END
        END

        FETCH NEXT FROM cur INTO @TicketId, @RuleId, @TriggerType, @SlaTarget, @AssignToUserId, @SetPriority, @RuleName;
    END
    CLOSE cur;
    DEALLOCATE cur;

    SELECT @Applied AS AppliedCount;
END
GO
