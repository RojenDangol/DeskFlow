namespace DeskFlow.Application.DTOs;

public sealed record SaveBusinessHoursSettingsRequest(bool IsEnabled, string TimeZoneId);
