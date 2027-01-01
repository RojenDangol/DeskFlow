using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Models;

public sealed class CreateTicketViewModel
{
    [System.ComponentModel.DataAnnotations.Required, System.ComponentModel.DataAnnotations.StringLength(200)]
    public string Subject { get; set; } = string.Empty;

    [System.ComponentModel.DataAnnotations.Required, System.ComponentModel.DataAnnotations.StringLength(20000)]
    public string Description { get; set; } = string.Empty;

    [System.ComponentModel.DataAnnotations.Display(Name = "Priority")]
    public DeskFlow.Domain.Enums.TicketPriority Priority { get; set; } = DeskFlow.Domain.Enums.TicketPriority.Medium;

    [System.ComponentModel.DataAnnotations.Display(Name = "Category")]
    public int? CategoryId { get; set; }
}

public sealed class TicketDetailsViewModel
{
    public TicketDto Ticket { get; set; } = null!;
    public IReadOnlyList<TicketAgentDto> Agents { get; set; } = Array.Empty<TicketAgentDto>();
    public IReadOnlyList<SelectListItem> Statuses { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<TicketCommentDto> Comments { get; set; } = Array.Empty<TicketCommentDto>();
    public IReadOnlyList<TicketAttachmentDto> Attachments { get; set; } = Array.Empty<TicketAttachmentDto>();
    public IReadOnlyList<TicketAuditEventDto> AuditEvents { get; set; } = Array.Empty<TicketAuditEventDto>();
    public IReadOnlyList<CannedResponseDto> CannedResponses { get; set; } = Array.Empty<CannedResponseDto>();
    public IReadOnlyList<TicketLinkDto> TicketLinks { get; set; } = Array.Empty<TicketLinkDto>();
    public TicketSatisfactionDto? Satisfaction { get; set; }
    public SubmitSatisfactionViewModel SatisfactionInput { get; set; } = new();
    public string? CurrentUserId { get; set; }
}

public sealed class SubmitSatisfactionViewModel
{
    public int TicketId { get; set; }
    [System.ComponentModel.DataAnnotations.Range(1, 5)]
    public byte Rating { get; set; } = 5;
    [System.ComponentModel.DataAnnotations.StringLength(1000)]
    public string? Comment { get; set; }
}

public static class TicketDisplay
{
    public static string PriorityBadge(DeskFlow.Domain.Enums.TicketPriority priority) => priority switch
    {
        DeskFlow.Domain.Enums.TicketPriority.Critical => "bg-danger",
        DeskFlow.Domain.Enums.TicketPriority.High => "bg-warning",
        DeskFlow.Domain.Enums.TicketPriority.Medium => "bg-info",
        _ => "bg-secondary"
    };

    public static string StatusBadge(DeskFlow.Domain.Enums.TicketStatus status) => status switch
    {
        DeskFlow.Domain.Enums.TicketStatus.New => "bg-primary",
        DeskFlow.Domain.Enums.TicketStatus.Open => "bg-info",
        DeskFlow.Domain.Enums.TicketStatus.InProgress => "bg-warning",
        DeskFlow.Domain.Enums.TicketStatus.Pending => "bg-secondary",
        DeskFlow.Domain.Enums.TicketStatus.Resolved => "bg-success",
        DeskFlow.Domain.Enums.TicketStatus.Closed => "bg-dark",
        _ => "bg-secondary"
    };

    public static string AuditBadge(DeskFlow.Domain.Enums.TicketAuditEventType eventType) => eventType switch
    {
        DeskFlow.Domain.Enums.TicketAuditEventType.Created => "bg-primary",
        DeskFlow.Domain.Enums.TicketAuditEventType.Assigned => "bg-info",
        DeskFlow.Domain.Enums.TicketAuditEventType.StatusChanged => "bg-warning",
        DeskFlow.Domain.Enums.TicketAuditEventType.CommentAdded => "bg-success",
        DeskFlow.Domain.Enums.TicketAuditEventType.InternalNoteAdded => "bg-secondary",
        DeskFlow.Domain.Enums.TicketAuditEventType.CommentDeleted => "bg-danger",
        DeskFlow.Domain.Enums.TicketAuditEventType.AttachmentAdded => "bg-primary",
        DeskFlow.Domain.Enums.TicketAuditEventType.AttachmentDeleted => "bg-danger",
        _ => "bg-secondary"
    };

    public static string FormatFileSize(long bytes) => bytes switch
    {
        >= 1024 * 1024 => $"{bytes / (1024.0 * 1024.0):0.##} MB",
        >= 1024 => $"{bytes / 1024.0:0.##} KB",
        _ => $"{bytes} B"
    };
}
