using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.Services;

public sealed class SlaPolicyService(ISlaPolicyRepository repository) : ISlaPolicyService
{
    private const int MaxResponseMinutes = 43_200;   // 30 days
    private const int MaxResolutionMinutes = 525_600; // 365 days

    public Task<IReadOnlyList<SlaPolicyDto>> GetAllAsync(CancellationToken cancellationToken = default)
        => repository.GetAllAsync(cancellationToken);

    public Task<SlaPolicyDto?> GetByIdAsync(int id, CancellationToken cancellationToken = default)
        => repository.GetByIdAsync(id, cancellationToken);

    public Task<SlaPolicyDto?> GetActiveByPriorityAsync(int priority, CancellationToken cancellationToken = default)
    {
        if (!Enum.IsDefined(typeof(TicketPriority), priority))
            throw new ArgumentException("A valid priority is required.", nameof(priority));

        return repository.GetActiveByPriorityAsync(priority, cancellationToken);
    }

    public async Task<int> CreateAsync(CreateSlaPolicyRequest request, CancellationToken cancellationToken = default)
    {
        Validate(request.Name, request.Priority, request.FirstResponseMinutes, request.ResolutionMinutes);
        return await repository.CreateAsync(request, cancellationToken);
    }

    public async Task<bool> UpdateAsync(UpdateSlaPolicyRequest request, CancellationToken cancellationToken = default)
    {
        if (request.Id <= 0)
            throw new ArgumentException("A valid SLA policy id is required.", nameof(request));

        Validate(request.Name, request.Priority, request.FirstResponseMinutes, request.ResolutionMinutes);
        return await repository.UpdateAsync(request, cancellationToken);
    }

    public async Task<bool> DeactivateAsync(int id, CancellationToken cancellationToken = default)
    {
        if (id <= 0)
            throw new ArgumentException("A valid SLA policy id is required.", nameof(id));

        return await repository.DeactivateAsync(id, cancellationToken);
    }

    private static void Validate(string name, TicketPriority priority, int firstResponseMinutes, int resolutionMinutes)
    {
        if (string.IsNullOrWhiteSpace(name))
            throw new ArgumentException("SLA policy name is required.", nameof(name));

        if (name.Trim().Length > 100)
            throw new ArgumentException("SLA policy name cannot exceed 100 characters.", nameof(name));

        if (!Enum.IsDefined(priority))
            throw new ArgumentException("A valid priority is required.", nameof(priority));

        if (firstResponseMinutes <= 0)
            throw new ArgumentException("First response target must be greater than 0 minutes.", nameof(firstResponseMinutes));

        if (firstResponseMinutes > MaxResponseMinutes)
            throw new ArgumentException("First response target cannot exceed 43200 minutes (30 days).", nameof(firstResponseMinutes));

        if (resolutionMinutes <= 0)
            throw new ArgumentException("Resolution target must be greater than 0 minutes.", nameof(resolutionMinutes));

        if (resolutionMinutes > MaxResolutionMinutes)
            throw new ArgumentException("Resolution target cannot exceed 525600 minutes (365 days).", nameof(resolutionMinutes));

        if (resolutionMinutes < firstResponseMinutes)
            throw new ArgumentException("Resolution target must be greater than or equal to the first response target.", nameof(resolutionMinutes));
    }
}
