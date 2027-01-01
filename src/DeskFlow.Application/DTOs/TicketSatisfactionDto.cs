namespace DeskFlow.Application.DTOs;

public sealed class TicketSatisfactionDto
{
    public int Id { get; set; }
    public int TicketId { get; set; }
    public string RequesterId { get; set; } = string.Empty;
    public string? RequesterName { get; set; }
    public byte Rating { get; set; }
    public string? Comment { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}

public sealed record SubmitTicketSatisfactionRequest(
    int TicketId,
    string RequesterId,
    byte Rating,
    string? Comment);
