namespace DeskFlow.Application.DTOs;

public sealed class SlaDashboardDto
{
    public SlaDashboardSummaryDto Summary { get; set; } = new();
    public IReadOnlyList<SlaPriorityBreakdownDto> ByPriority { get; set; } = Array.Empty<SlaPriorityBreakdownDto>();
    public IReadOnlyList<SlaPolicyBreakdownDto> ByPolicy { get; set; } = Array.Empty<SlaPolicyBreakdownDto>();
    public IReadOnlyList<SlaAttentionTicketDto> Attention { get; set; } = Array.Empty<SlaAttentionTicketDto>();
    public IReadOnlyList<SlaBreachDto> RecentBreaches { get; set; } = Array.Empty<SlaBreachDto>();
}
