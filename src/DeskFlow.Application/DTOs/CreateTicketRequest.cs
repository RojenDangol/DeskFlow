using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

public sealed record CreateTicketRequest(
    string Subject,
    string Description,
    TicketPriority Priority,
    int? CategoryId,
    string RequesterId);
