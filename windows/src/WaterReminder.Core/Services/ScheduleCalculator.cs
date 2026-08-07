using WaterReminder.Core.Models;

namespace WaterReminder.Core.Services;

public enum WaterCheckpointKind
{
    Start,
    Progress,
    Final,
}

public sealed class WaterCheckpoint
{
    public required DateTime Date { get; init; }
    public required WaterCheckpointKind Kind { get; init; }
    public required int ExpectedMl { get; init; }
    public required string Identifier { get; init; }
}

public static class ScheduleCalculator
{
    public static string DateKey(DateTime date) => date.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture);

    public static DateTime AtMinuteOfDay(DateTime day, int minuteOfDay) => day.Date.AddMinutes(minuteOfDay);

    public static IReadOnlyList<string> LastSevenDateKeys(DateTime date)
    {
        var keys = new List<string>(7);
        for (var offset = 6; offset >= 0; offset--)
        {
            keys.Add(DateKey(date.Date.AddDays(-offset)));
        }

        return keys;
    }

    public static int TotalActiveMinutes(AppSettings settings)
    {
        var morning = Math.Max(0, settings.LunchStartMinute - settings.ActiveStartMinute);
        var afternoon = Math.Max(0, settings.ActiveEndMinute - settings.AfternoonStartMinute);
        return morning + afternoon;
    }

    public static int ActiveMinutesElapsed(DateTime date, AppSettings settings)
    {
        var elapsed = 0;
        foreach (var (start, end) in WorkSessions(settings))
        {
            var startDate = AtMinuteOfDay(date, start);
            var endDate = AtMinuteOfDay(date, end);
            if (date <= startDate)
            {
                continue;
            }

            elapsed += date >= endDate
                ? Math.Max(0, end - start)
                : Math.Max(0, (int)Math.Floor((date - startDate).TotalMinutes));
        }

        return Math.Clamp(elapsed, 0, Math.Max(0, TotalActiveMinutes(settings)));
    }

    public static bool IsInsideWorkSession(DateTime date, AppSettings settings)
    {
        return WorkSessions(settings).Any(session =>
        {
            var start = AtMinuteOfDay(date, session.Start);
            var end = AtMinuteOfDay(date, session.End);
            return date >= start && date < end;
        });
    }

    public static int ExpectedAmountAt(DateTime date, AppSettings settings)
    {
        var totalMinutes = Math.Max(1, TotalActiveMinutes(settings));
        var elapsedMinutes = ActiveMinutesElapsed(date, settings);
        if (elapsedMinutes <= 0)
        {
            return 0;
        }

        if (elapsedMinutes >= totalMinutes)
        {
            return settings.DailyGoalMl;
        }

        return (int)Math.Ceiling(settings.DailyGoalMl * (double)elapsedMinutes / totalMinutes);
    }

    public static WaterCheckpoint? LatestCheckpoint(DateTime date, AppSettings settings)
    {
        WaterCheckpoint? latest = null;
        foreach (var checkpoint in WaterCheckpointsForDate(date, settings))
        {
            if (checkpoint.Date > date)
            {
                break;
            }

            latest = checkpoint;
        }

        return latest;
    }

    public static DateTime NextCheckpointDate(DateTime date, AppSettings settings)
    {
        var next = WaterCheckpointsForDate(date, settings).FirstOrDefault(candidate => candidate.Date > date);
        return next?.Date ?? AtMinuteOfDay(date.AddDays(1), settings.ActiveStartMinute);
    }

    public static DateTime? LatestEyeReminderDate(DateTime date, AppSettings settings) =>
        LatestRecurringReminderDate(date, settings, settings.EyeIntervalMinutes);

    public static DateTime NextEyeReminderDate(DateTime date, AppSettings settings) =>
        NextRecurringReminderDate(date, settings, settings.EyeIntervalMinutes);

    public static DateTime? LatestMovementReminderDate(DateTime date, AppSettings settings) =>
        LatestRecurringReminderDate(date, settings, settings.MovementIntervalMinutes);

    public static DateTime NextMovementReminderDate(DateTime date, AppSettings settings) =>
        NextRecurringReminderDate(date, settings, settings.MovementIntervalMinutes);

    public static string ReminderIdentifier(string prefix, DateTime date) =>
        $"{prefix}-{DateKey(date)}-{date:HH:mm}";

    private static IReadOnlyList<WaterCheckpoint> WaterCheckpointsForDate(DateTime date, AppSettings settings)
    {
        var checkpoints = new List<WaterCheckpoint>
        {
            MakeCheckpoint(AtMinuteOfDay(date, settings.ActiveStartMinute), WaterCheckpointKind.Start, settings),
        };

        var interval = Math.Max(1, settings.WaterIntervalMinutes);
        foreach (var (start, end) in WorkSessions(settings))
        {
            for (var minute = start + interval; minute < end; minute += interval)
            {
                checkpoints.Add(MakeCheckpoint(AtMinuteOfDay(date, minute), WaterCheckpointKind.Progress, settings));
            }
        }

        checkpoints.Add(MakeCheckpoint(AtMinuteOfDay(date, settings.ActiveEndMinute), WaterCheckpointKind.Final, settings));
        return checkpoints.OrderBy(checkpoint => checkpoint.Date).ToArray();
    }

    private static WaterCheckpoint MakeCheckpoint(DateTime date, WaterCheckpointKind kind, AppSettings settings)
    {
        return new WaterCheckpoint
        {
            Date = date,
            Kind = kind,
            ExpectedMl = kind == WaterCheckpointKind.Start ? 0 : ExpectedAmountAt(date, settings),
            Identifier = ReminderIdentifier("water", date),
        };
    }

    private static DateTime? LatestRecurringReminderDate(
        DateTime date,
        AppSettings settings,
        int intervalMinutes)
    {
        DateTime? latest = null;
        var interval = Math.Max(1, intervalMinutes);
        foreach (var (start, end) in WorkSessions(settings))
        {
            for (var minute = start + interval; minute < end; minute += interval)
            {
                var candidate = AtMinuteOfDay(date, minute);
                if (candidate > date)
                {
                    return latest;
                }

                latest = candidate;
            }
        }

        return latest;
    }

    private static DateTime NextRecurringReminderDate(
        DateTime date,
        AppSettings settings,
        int intervalMinutes)
    {
        var interval = Math.Max(1, intervalMinutes);
        foreach (var (start, end) in WorkSessions(settings))
        {
            for (var minute = start + interval; minute < end; minute += interval)
            {
                var candidate = AtMinuteOfDay(date, minute);
                if (candidate > date)
                {
                    return candidate;
                }
            }
        }

        return AtMinuteOfDay(date.AddDays(1), settings.ActiveStartMinute + interval);
    }

    private static IEnumerable<(int Start, int End)> WorkSessions(AppSettings settings)
    {
        yield return (settings.ActiveStartMinute, settings.LunchStartMinute);
        yield return (settings.AfternoonStartMinute, settings.ActiveEndMinute);
    }
}
