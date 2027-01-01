using System.Globalization;
using System.Text;
using DeskFlow.Application.DTOs;
using DeskFlow.Application.Interfaces;
using DeskFlow.Domain.Enums;

namespace DeskFlow.Application.Services;

public sealed class ReportService(IReportRepository repository) : IReportService
{
    public Task<IReadOnlyList<TicketReportRowDto>> GetTicketsAsync(TicketReportFilter filter, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(filter);
        var normalized = filter with
        {
            AssigneeId = string.IsNullOrWhiteSpace(filter.AssigneeId) ? null : filter.AssigneeId.Trim(),
            Search = string.IsNullOrWhiteSpace(filter.Search) ? null : filter.Search.Trim(),
            CategoryId = filter.CategoryId > 0 ? filter.CategoryId : null
        };

        if (normalized.FromUtc.HasValue && normalized.ToUtcExclusive.HasValue && normalized.FromUtc.Value >= normalized.ToUtcExclusive.Value)
            throw new ArgumentException("The From date must be before the To date.");

        return repository.GetTicketsAsync(normalized, cancellationToken);
    }

    public byte[] BuildTicketsCsv(IEnumerable<TicketReportRowDto> rows)
    {
        ArgumentNullException.ThrowIfNull(rows);
        var sb = new StringBuilder();
        sb.AppendLine("Ticket Number,Subject,Status,Priority,Category,Requester,Requester Email,Assignee,SLA Policy,Created (UTC),First Responded (UTC),First Response Due (UTC),First Response Result,Resolved (UTC),Resolution Due (UTC),Resolution Result,CSAT Rating,CSAT Comment");

        foreach (var r in rows)
        {
            var status = Enum.IsDefined(typeof(TicketStatus), (int)r.Status) ? ((TicketStatus)r.Status).ToString() : r.Status.ToString(CultureInfo.InvariantCulture);
            var priority = Enum.IsDefined(typeof(TicketPriority), (int)r.Priority) ? ((TicketPriority)r.Priority).ToString() : r.Priority.ToString(CultureInfo.InvariantCulture);
            var csatRating = r.CsatRating.HasValue ? r.CsatRating.Value.ToString(CultureInfo.InvariantCulture) : string.Empty;
            sb.AppendLine(string.Join(",",
                Csv(r.TicketNumber),
                Csv(r.Subject),
                Csv(status),
                Csv(priority),
                Csv(r.CategoryName),
                Csv(r.RequesterName),
                Csv(r.RequesterEmail),
                Csv(r.AssigneeName),
                Csv(r.SlaPolicyName),
                Csv(FormatDate(r.CreatedAtUtc)),
                Csv(FormatDate(r.FirstRespondedAtUtc)),
                Csv(FormatDate(r.FirstResponseDueAtUtc)),
                Csv(ResponseResult(r)),
                Csv(FormatDate(r.ResolvedAtUtc)),
                Csv(FormatDate(r.ResolutionDueAtUtc)),
                Csv(ResolutionResult(r)),
                Csv(csatRating),
                Csv(r.CsatComment)));
        }

        // UTF-8 BOM helps Excel open UTF-8 CSVs correctly.
        var utf8Bom = Encoding.UTF8.GetPreamble();
        var bytes = Encoding.UTF8.GetBytes(sb.ToString());
        return [.. utf8Bom, .. bytes];
    }

    private static string ResponseResult(TicketReportRowDto r)
    {
        if (r.FirstResponseMet) return "Met";
        if (r.FirstResponseBreached) return "Breached";
        return "Pending";
    }

    private static string ResolutionResult(TicketReportRowDto r)
    {
        if (r.ResolutionMet) return "Met";
        if (r.ResolutionBreached) return "Breached";
        return "Pending";
    }

    private static string FormatDate(DateTime? value)
        => value.HasValue ? value.Value.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture) : string.Empty;

    private static string FormatDate(DateTime value)
        => value.ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture);

    private static string Csv(string? value)
    {
        if (string.IsNullOrEmpty(value)) return string.Empty;
        var needsQuotes = value.Contains(',') || value.Contains('"') || value.Contains('\n') || value.Contains('\r');
        if (!needsQuotes) return value;
        return "\"" + value.Replace("\"", "\"\"") + "\"";
    }
}
