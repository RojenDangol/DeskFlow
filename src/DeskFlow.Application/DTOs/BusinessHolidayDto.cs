namespace DeskFlow.Application.DTOs;

// A full day when SLA clocks are paused.
public sealed class BusinessHolidayDto
{
    public int Id { get; set; }
    public DateTime HolidayDate { get; set; }
    public string Name { get; set; } = string.Empty;
    public DateTime CreatedAtUtc { get; set; }
}
