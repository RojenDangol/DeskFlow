namespace DeskFlow.Application.DTOs;

public sealed record CreateTicketCommentRequest(
    int TicketId,
    string AuthorId,
    string Body,
    bool IsInternal);
