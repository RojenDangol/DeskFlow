using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

public sealed record UpdateSlaPolicyRequest(
    int Id,
    string Name,
    TicketPriority Priority,
    int FirstResponseMinutes,
    int ResolutionMinutes,
    bool IsActive);
