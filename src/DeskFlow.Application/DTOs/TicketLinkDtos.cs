namespace DeskFlow.Application.DTOs;

public sealed class TicketLinkDto
{
    public int Id { get; set; }
    public int SourceTicketId { get; set; }
    public int TargetTicketId { get; set; }
    public byte LinkType { get; set; } // 1=Related, 2=Duplicate
    public string? CreatedById { get; set; }
    public string? CreatedByName { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public int LinkedTicketId { get; set; }
    public string LinkedTicketNumber { get; set; } = string.Empty;
    public string LinkedSubject { get; set; } = string.Empty;
    public DeskFlow.Domain.Enums.TicketStatus LinkedStatus { get; set; }
    public DeskFlow.Domain.Enums.TicketPriority LinkedPriority { get; set; }
}

public sealed record CreateTicketLinkRequest(
    int SourceTicketId,
    int TargetTicketId,
    byte LinkType,
    string? CreatedById);
