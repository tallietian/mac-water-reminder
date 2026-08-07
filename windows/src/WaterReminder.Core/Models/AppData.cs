namespace WaterReminder.Core.Models;

public sealed class AppData
{
    public int SchemaVersion { get; set; } = 1;
    public AppSettings Settings { get; set; } = new();
    public Dictionary<string, List<WaterEntry>> WaterRecords { get; set; } = new();
    public Dictionary<string, WellnessSummary> WellnessRecords { get; set; } = new();
    public ReminderState ReminderState { get; set; } = new();
}

public sealed class WaterEntry
{
    public DateTime Timestamp { get; set; }
    public int AmountMl { get; set; }
}

public sealed class WellnessSummary
{
    public int EyeDue { get; set; }
    public int EyeCompleted { get; set; }
    public int MovementDue { get; set; }
    public int MovementCompleted { get; set; }

    public WellnessSummary Clone() => (WellnessSummary)MemberwiseClone();
}

public sealed class ReminderState
{
    public string? LastWaterCheckpointId { get; set; }
    public string? LastEyeReminderId { get; set; }
    public string? LastMovementReminderId { get; set; }
    public DateTime? WaterSnoozeUntil { get; set; }
    public int WaterSnoozeExpectedMl { get; set; }
    public DateTime? MovementSnoozeUntil { get; set; }
}

public sealed class DaySummary
{
    public required string DateKey { get; init; }
    public required DateTime Date { get; init; }
    public int TotalMl { get; init; }
    public int EyeDue { get; init; }
    public int EyeCompleted { get; init; }
    public int MovementDue { get; init; }
    public int MovementCompleted { get; init; }
}
