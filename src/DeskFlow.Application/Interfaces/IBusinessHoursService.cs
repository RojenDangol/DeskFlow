using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface IBusinessHoursService
{
    Task<BusinessHoursSettingsDto> GetSettingsAsync(CancellationToken cancellationToken = default);
    Task SaveSettingsAsync(SaveBusinessHoursSettingsRequest request, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<BusinessHoursDayDto>> GetWeekAsync(CancellationToken cancellationToken = default);
    Task SaveWeekAsync(IReadOnlyList<BusinessHoursDayDto> days, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<BusinessHolidayDto>> GetHolidaysAsync(CancellationToken cancellationToken = default);
    Task<int> AddHolidayAsync(CreateBusinessHolidayRequest request, CancellationToken cancellationToken = default);
    Task<bool> DeleteHolidayAsync(int id, CancellationToken cancellationToken = default);
    Task<IReadOnlyList<BusinessTimeZoneDto>> GetTimeZonesAsync(CancellationToken cancellationToken = default);
    Task<BusinessHoursSummaryDto> GetSummaryAsync(CancellationToken cancellationToken = default);
    Task<int> RecalculateOpenTicketsAsync(CancellationToken cancellationToken = default);
}
