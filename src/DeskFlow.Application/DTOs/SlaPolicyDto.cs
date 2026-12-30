using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.DTOs;

// Class (not a positional record) because Dapper maps TINYINT columns to enum properties
// through setters; record constructor matching would require an exact byte parameter.
public sealed class SlaPolicyDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public TicketPriority Priority { get; set; }
    public int FirstResponseMinutes { get; set; }
    public int ResolutionMinutes { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? UpdatedAtUtc { get; set; }
}
