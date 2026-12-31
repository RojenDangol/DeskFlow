namespace DeskFlow.Application.DTOs;

public enum EmailEventType
{
    TicketCreated = 1,
    TicketAssigned = 2,
    StatusChanged = 3,
    CommentAdded = 4,
    SlaAlert = 5
}

public sealed class EmailSettingsDto
{
    public string SmtpHost { get; set; } = string.Empty;
    public int SmtpPort { get; set; } = 25;
    public string? SmtpUsername { get; set; }
    public string? SmtpPassword { get; set; }
    public bool EnableSsl { get; set; }
    public string SenderEmail { get; set; } = string.Empty;
    public string SenderName { get; set; } = string.Empty;
    public bool IsEnabled { get; set; }
    public DateTime? UpdatedAtUtc { get; set; }
}

public sealed record SaveEmailSettingsRequest(
    string SmtpHost,
    int SmtpPort,
    string? SmtpUsername,
    string? SmtpPassword,
    bool EnableSsl,
    string SenderEmail,
    string SenderName,
    bool IsEnabled);

public sealed class EmailPreferencesDto
{
    public string UserId { get; set; } = string.Empty;
    public bool EmailOnTicketCreated { get; set; } = true;
    public bool EmailOnTicketAssigned { get; set; } = true;
    public bool EmailOnStatusChanged { get; set; } = true;
    public bool EmailOnCommentAdded { get; set; } = true;
    public bool EmailOnSlaAlert { get; set; } = true;
    public DateTime? UpdatedAtUtc { get; set; }
}

public sealed record SaveEmailPreferencesRequest(
    string UserId,
    bool EmailOnTicketCreated,
    bool EmailOnTicketAssigned,
    bool EmailOnStatusChanged,
    bool EmailOnCommentAdded,
    bool EmailOnSlaAlert);

public sealed class EmailQueueItemDto
{
    public int Id { get; set; }
    public string ToEmail { get; set; } = string.Empty;
    public string? ToName { get; set; }
    public string Subject { get; set; } = string.Empty;
    public string Body { get; set; } = string.Empty;
    public bool IsHtml { get; set; } = true;
    public string Status { get; set; } = "Pending";
    public int RetryCount { get; set; }
    public string? ErrorMessage { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? SentAtUtc { get; set; }
}

public sealed record EnqueueEmailRequest(
    string ToEmail,
    string? ToName,
    string Subject,
    string Body,
    bool IsHtml = true);
