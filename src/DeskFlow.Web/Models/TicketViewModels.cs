using System.ComponentModel.DataAnnotations;
using DeskFlow.Application.DTOs;
using DeskFlow.Domain.Enums;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace DeskFlow.Web.Models;

public sealed class CreateTicketViewModel
{
    [Required, StringLength(200)]
    public string Subject { get; set; } = string.Empty;

    [Required, StringLength(20000)]
    public string Description { get; set; } = string.Empty;

    [Display(Name = "Priority")]
    public TicketPriority Priority { get; set; } = TicketPriority.Medium;

    [Display(Name = "Category")]
    public int? CategoryId { get; set; }
}

public sealed class TicketDetailsViewModel
{
    public TicketDto Ticket { get; set; } = null!;
    public IReadOnlyList<TicketAgentDto> Agents { get; set; } = Array.Empty<TicketAgentDto>();
    public IReadOnlyList<SelectListItem> Statuses { get; set; } = Array.Empty<SelectListItem>();
    public IReadOnlyList<TicketCommentDto> Comments { get; set; } = Array.Empty<TicketCommentDto>();
    public IReadOnlyList<TicketAttachmentDto> Attachments { get; set; } = Array.Empty<TicketAttachmentDto>();
    public string? CurrentUserId { get; set; }
}

public static class TicketDisplay
{
    public static string PriorityBadge(TicketPriority priority) => priority switch
    {
        TicketPriority.Critical => "bg-danger",
        TicketPriority.High => "bg-warning",
        TicketPriority.Medium => "bg-info",
        _ => "bg-secondary"
    };

    public static string StatusBadge(TicketStatus status) => status switch
    {
        TicketStatus.New => "bg-primary",
        TicketStatus.Open => "bg-info",
        TicketStatus.InProgress => "bg-warning",
        TicketStatus.Pending => "bg-secondary",
        TicketStatus.Resolved => "bg-success",
        TicketStatus.Closed => "bg-dark",
        _ => "bg-secondary"
    };

    public static string FormatFileSize(long bytes) => bytes switch
    {
        >= 1024 * 1024 => $"{bytes / (1024.0 * 1024.0):0.##} MB",
        >= 1024 => $"{bytes / 1024.0:0.##} KB",
        _ => $"{bytes} B"
    };
}
