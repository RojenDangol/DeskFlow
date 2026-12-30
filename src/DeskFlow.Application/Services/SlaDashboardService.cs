using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class SlaDashboardService(ISlaDashboardRepository repository) : ISlaDashboardService
{
    private const int MaxRangeDays = 3650;

    public Task<SlaDashboardDto> GetDashboardAsync(int? days, CancellationToken cancellationToken = default)
    {
        if (days is < 1 or > MaxRangeDays)
            throw new ArgumentException($"The reporting range must be between 1 and {MaxRangeDays} days.", nameof(days));

        return repository.GetDashboardAsync(days, cancellationToken);
    }
}
