using DeskFlow.Application.DTOs;

namespace DeskFlow.Application.Interfaces;

public interface ISlaDashboardRepository
{
    Task<SlaDashboardDto> GetDashboardAsync(int? days, CancellationToken cancellationToken = default);
}
