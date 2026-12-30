using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ISlaDashboardService
{
    Task<SlaDashboardDto> GetDashboardAsync(int? days, CancellationToken cancellationToken = default);
}
