using System.Net;
using System.Net.Mail;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class EmailService(IEmailRepository repository) : IEmailService
{
    public Task<EmailSettingsDto> GetSettingsAsync(CancellationToken cancellationToken = default)
        => repository.GetSettingsAsync(cancellationToken);

    public async Task SaveSettingsAsync(SaveEmailSettingsRequest request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.SmtpHost))
            throw new ArgumentException("SMTP host is required.", nameof(request));

        if (request.SmtpHost.Trim().Length > 200)
            throw new ArgumentException("SMTP host cannot exceed 200 characters.", nameof(request));

        if (request.SmtpPort is < 1 or > 65535)
            throw new ArgumentOutOfRangeException(nameof(request), "SMTP port must be between 1 and 65535.");

        if (string.IsNullOrWhiteSpace(request.SenderEmail) || !MailAddress.TryCreate(request.SenderEmail.Trim(), out _))
            throw new ArgumentException("A valid sender email address is required.", nameof(request));

        if (string.IsNullOrWhiteSpace(request.SenderName))
            throw new ArgumentException("Sender name is required.", nameof(request));

        if (request.SenderName.Trim().Length > 150)
            throw new ArgumentException("Sender name cannot exceed 150 characters.", nameof(request));

        var normalized = new SaveEmailSettingsRequest(
            request.SmtpHost.Trim(),
            request.SmtpPort,
            string.IsNullOrWhiteSpace(request.SmtpUsername) ? null : request.SmtpUsername.Trim(),
            string.IsNullOrEmpty(request.SmtpPassword) ? null : request.SmtpPassword,
            request.EnableSsl,
            request.SenderEmail.Trim(),
            request.SenderName.Trim(),
            request.IsEnabled);

        await repository.SaveSettingsAsync(normalized, cancellationToken);
    }

    public Task<EmailPreferencesDto> GetPreferencesAsync(string userId, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(userId))
            throw new ArgumentException("A valid user id is required.", nameof(userId));

        return repository.GetPreferencesAsync(userId, cancellationToken);
    }

    public Task SavePreferencesAsync(SaveEmailPreferencesRequest request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.UserId))
            throw new ArgumentException("A valid user id is required.", nameof(request));

        return repository.SavePreferencesAsync(request, cancellationToken);
    }

    public async Task<bool> TryQueueForUserAsync(
        string userId,
        string toEmail,
        string? toName,
        EmailEventType eventType,
        string subject,
        string htmlBody,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(userId) || string.IsNullOrWhiteSpace(toEmail))
            return false;

        if (!MailAddress.TryCreate(toEmail.Trim(), out _))
            return false;

        var settings = await repository.GetSettingsAsync(cancellationToken);
        if (!settings.IsEnabled)
            return false;

        var prefs = await repository.GetPreferencesAsync(userId, cancellationToken);
        var optedIn = eventType switch
        {
            EmailEventType.TicketCreated => prefs.EmailOnTicketCreated,
            EmailEventType.TicketAssigned => prefs.EmailOnTicketAssigned,
            EmailEventType.StatusChanged => prefs.EmailOnStatusChanged,
            EmailEventType.CommentAdded => prefs.EmailOnCommentAdded,
            EmailEventType.SlaAlert => prefs.EmailOnSlaAlert,
            _ => false
        };

        if (!optedIn)
            return false;

        var trimmedSubject = subject.Trim();
        if (trimmedSubject.Length > 300)
            trimmedSubject = trimmedSubject[..300];

        await repository.EnqueueAsync(
            new EnqueueEmailRequest(
                toEmail.Trim(),
                string.IsNullOrWhiteSpace(toName) ? null : toName.Trim(),
                trimmedSubject,
                htmlBody,
                IsHtml: true),
            cancellationToken);

        return true;
    }

    public async Task SendTestEmailAsync(string toEmail, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(toEmail) || !MailAddress.TryCreate(toEmail.Trim(), out _))
            throw new ArgumentException("Enter a valid recipient email address.", nameof(toEmail));

        var settings = await repository.GetSettingsAsync(cancellationToken);
        if (string.IsNullOrWhiteSpace(settings.SmtpHost))
            throw new InvalidOperationException("SMTP host is not configured.");

        var body = """
            <div style="font-family: system-ui, -apple-system, sans-serif; max-width: 560px; margin: 0 auto; padding: 24px; color: #1f2937;">
                <h2 style="margin: 0 0 12px; color: #111827;">DeskFlow SMTP test</h2>
                <p style="margin: 0 0 12px; line-height: 1.5;">
                    This is a test email from your DeskFlow Helpdesk instance. If you can read this, your outbound SMTP settings are working.
                </p>
                <p style="margin: 0; font-size: 13px; color: #6b7280;">
                    Sent via DeskFlow Email Notifications.
                </p>
            </div>
            """;

        await SendViaSmtpAsync(
            settings,
            toEmail.Trim(),
            null,
            "DeskFlow test email",
            body,
            isHtml: true,
            cancellationToken);
    }

    public async Task<int> ProcessPendingQueueAsync(int batchSize = 20, CancellationToken cancellationToken = default)
    {
        var settings = await repository.GetSettingsAsync(cancellationToken);
        if (!settings.IsEnabled)
            return 0;

        var pending = await repository.GetPendingAsync(Math.Clamp(batchSize, 1, 100), cancellationToken);
        if (pending.Count == 0)
            return 0;

        var sentCount = 0;
        foreach (var item in pending)
        {
            if (cancellationToken.IsCancellationRequested)
                break;

            try
            {
                await SendViaSmtpAsync(
                    settings,
                    item.ToEmail,
                    item.ToName,
                    item.Subject,
                    item.Body,
                    item.IsHtml,
                    cancellationToken);

                await repository.MarkSentAsync(item.Id, cancellationToken);
                sentCount++;
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                await repository.MarkFailedAsync(item.Id, ex.Message, cancellationToken);
            }
        }

        return sentCount;
    }

    private static async Task SendViaSmtpAsync(
        EmailSettingsDto settings,
        string toEmail,
        string? toName,
        string subject,
        string body,
        bool isHtml,
        CancellationToken cancellationToken)
    {
        using var message = new MailMessage
        {
            From = new MailAddress(settings.SenderEmail, settings.SenderName),
            Subject = subject,
            Body = body,
            IsBodyHtml = isHtml
        };
        message.To.Add(string.IsNullOrWhiteSpace(toName)
            ? new MailAddress(toEmail)
            : new MailAddress(toEmail, toName));

        using var client = new SmtpClient(settings.SmtpHost, settings.SmtpPort)
        {
            EnableSsl = settings.EnableSsl,
            DeliveryMethod = SmtpDeliveryMethod.Network,
            Timeout = 15_000
        };

        if (!string.IsNullOrWhiteSpace(settings.SmtpUsername))
        {
            client.UseDefaultCredentials = false;
            client.Credentials = new NetworkCredential(settings.SmtpUsername, settings.SmtpPassword ?? string.Empty);
        }
        else
        {
            client.UseDefaultCredentials = true;
        }

        await client.SendMailAsync(message, cancellationToken);
    }
}
