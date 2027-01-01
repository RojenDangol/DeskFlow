using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;

namespace DeskFlow.Application.Services;

public sealed class TicketAuditService(ITicketAuditRepository repository) : ITicketAuditService
{
    public Task<IReadOnlyList<TicketAuditEventDto>> GetByTicketAsync(int ticketId, bool includeInternal, CancellationToken cancellationToken = default)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(ticketId);
        return repository.GetByTicketAsync(ticketId, includeInternal, cancellationToken);
    }

    public async Task LogAsync(CreateTicketAuditEventRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(request.TicketId);

        if (string.IsNullOrWhiteSpace(request.Title))
            throw new ArgumentException("Audit title is required.", nameof(request));

        try
        {
            await repository.CreateAsync(request with
            {
                Title = request.Title.Trim(),
                Details = string.IsNullOrWhiteSpace(request.Details) ? null : request.Details.Trim()
            }, cancellationToken);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            // Audit logging must never break the main ticket workflow.
        }
    }
}
