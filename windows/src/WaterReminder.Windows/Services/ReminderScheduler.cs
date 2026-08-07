using System.Globalization;
using System.Windows.Threading;
using WaterReminder.Core.Models;
using WaterReminder.Core.Services;

namespace WaterReminder.WindowsApp.Services;

internal enum ReminderKind
{
    Water,
    EyeBreak,
    MovementPrompt,
}

internal sealed class ReminderEventArgs : EventArgs
{
    public required ReminderKind Kind { get; init; }
    public required string Title { get; init; }
    public required string Body { get; init; }
    public int ExpectedMl { get; init; }
    public int DurationSeconds { get; init; }
    public int SnoozeMinutes { get; init; }
    public int WaterShortfallMl { get; init; }
    public bool IsTest { get; init; }
}

internal sealed class ReminderScheduler : IDisposable
{
    private readonly LocalStore _store;
    private readonly DispatcherTimer _timer;
    private bool _isEvaluating;

    public ReminderScheduler(LocalStore store)
    {
        _store = store;
        _timer = new DispatcherTimer(DispatcherPriority.Background)
        {
            Interval = TimeSpan.FromSeconds(10),
        };
        _timer.Tick += Timer_Tick;
        _store.SettingsChanged += Store_SettingsChanged;
    }

    public event EventHandler<ReminderEventArgs>? ReminderRaised;

    public void Start()
    {
        _timer.Start();
        Evaluate(DateTime.Now);
    }

    public void SnoozeWater(int expectedMl)
    {
        var state = _store.Data.ReminderState;
        state.WaterSnoozeUntil = DateTime.Now.AddMinutes(_store.Settings.WaterSnoozeMinutes);
        state.WaterSnoozeExpectedMl = Math.Max(expectedMl, _store.TodayTotal);
        _store.CommitReminderState();
    }

    public void SnoozeMovement()
    {
        _store.Data.ReminderState.MovementSnoozeUntil =
            DateTime.Now.AddMinutes(_store.Settings.MovementSnoozeMinutes);
        _store.CommitReminderState();
    }

    public string NextReminderDescription()
    {
        var now = DateTime.Now;
        var settings = _store.Settings;
        var parts = new List<string>(2);

        if (settings.EyeRemindersEnabled)
        {
            parts.Add($"护眼 {TimeText(ScheduleCalculator.NextEyeReminderDate(now, settings), now)}");
        }

        if (settings.MovementRemindersEnabled)
        {
            var movement = ScheduleCalculator.NextMovementReminderDate(now, settings);
            var snooze = _store.Data.ReminderState.MovementSnoozeUntil;
            if (snooze.HasValue && snooze.Value > now && snooze.Value < movement)
            {
                movement = snooze.Value;
            }

            parts.Add($"起身 {TimeText(movement, now)}");
        }

        if (parts.Count > 0)
        {
            return string.Join(" · ", parts);
        }

        if (_store.TodayTotal >= settings.DailyGoalMl)
        {
            return "今日饮水已完成";
        }

        var water = ScheduleCalculator.NextCheckpointDate(now, settings);
        var waterSnooze = _store.Data.ReminderState.WaterSnoozeUntil;
        if (waterSnooze.HasValue && waterSnooze.Value > now && waterSnooze.Value < water)
        {
            water = waterSnooze.Value;
        }

        return $"饮水 {TimeText(water, now)}";
    }

    public ReminderEventArgs CreateTestReminder(ReminderKind kind)
    {
        return kind switch
        {
            ReminderKind.EyeBreak => new ReminderEventArgs
            {
                Kind = kind,
                Title = "测试：护眼休息",
                Body = "把视线移到约 6 米外，缓慢、完整地眨眼。",
                DurationSeconds = 12,
                IsTest = true,
            },
            ReminderKind.MovementPrompt => new ReminderEventArgs
            {
                Kind = kind,
                Title = "测试：现在站起来",
                Body = "离开椅子，完成一次短暂的活动提醒测试。",
                DurationSeconds = 15,
                SnoozeMinutes = _store.Settings.MovementSnoozeMinutes,
                IsTest = true,
            },
            _ => new ReminderEventArgs
            {
                Kind = ReminderKind.Water,
                Title = "测试：该补水了",
                Body = "这是 Windows 饮水提醒的显示效果。",
                ExpectedMl = Math.Max(250, _store.TodayTotal),
                SnoozeMinutes = _store.Settings.WaterSnoozeMinutes,
                IsTest = true,
            },
        };
    }

    public void Dispose()
    {
        _timer.Stop();
        _timer.Tick -= Timer_Tick;
        _store.SettingsChanged -= Store_SettingsChanged;
    }

    private void Timer_Tick(object? sender, EventArgs e) => Evaluate(DateTime.Now);

    private void Store_SettingsChanged(object? sender, EventArgs e)
    {
        var state = _store.Data.ReminderState;
        state.WaterSnoozeUntil = null;
        state.WaterSnoozeExpectedMl = 0;
        state.MovementSnoozeUntil = null;
        _store.CommitReminderState();
    }

    private void Evaluate(DateTime now)
    {
        if (_isEvaluating)
        {
            return;
        }

        _isEvaluating = true;
        try
        {
            _store.RefreshForNewDayIfNeeded();
            var movementDate = EvaluateLatestMovement(now);
            EvaluateLatestWater(now, movementDate);
            EvaluateLatestEye(now, movementDate);
            EvaluateWaterSnooze(now);
            EvaluateMovementSnooze(now);
        }
        finally
        {
            _isEvaluating = false;
        }
    }

    private DateTime? EvaluateLatestMovement(DateTime now)
    {
        var settings = _store.Settings;
        if (!settings.MovementRemindersEnabled)
        {
            return null;
        }

        var reminderDate = ScheduleCalculator.LatestMovementReminderDate(now, settings);
        if (reminderDate is null)
        {
            return null;
        }

        var identifier = ScheduleCalculator.ReminderIdentifier("movement", reminderDate.Value);
        var state = _store.Data.ReminderState;
        if (identifier == state.LastMovementReminderId)
        {
            return null;
        }

        state.LastMovementReminderId = identifier;
        _store.CommitReminderState();
        if ((now - reminderDate.Value).TotalMinutes > 5 || IdleTimeService.GetIdleSeconds() >= 180)
        {
            return null;
        }

        var total = _store.TodayTotal;
        var expected = ScheduleCalculator.ExpectedAmountAt(reminderDate.Value, settings);
        var shortfall = Math.Max(0, expected - total);
        RaiseMovement(shortfall, recordDue: true);
        return reminderDate;
    }

    private void EvaluateLatestEye(DateTime now, DateTime? suppressDate)
    {
        var settings = _store.Settings;
        if (!settings.EyeRemindersEnabled)
        {
            return;
        }

        var reminderDate = ScheduleCalculator.LatestEyeReminderDate(now, settings);
        if (reminderDate is null)
        {
            return;
        }

        var identifier = ScheduleCalculator.ReminderIdentifier("eye", reminderDate.Value);
        var state = _store.Data.ReminderState;
        if (identifier == state.LastEyeReminderId)
        {
            return;
        }

        state.LastEyeReminderId = identifier;
        _store.CommitReminderState();
        if (SameMinute(reminderDate.Value, suppressDate) ||
            (now - reminderDate.Value).TotalMinutes > 2 ||
            IdleTimeService.GetIdleSeconds() >= 60)
        {
            return;
        }

        _store.RecordWellnessDue("eye");
        ReminderRaised?.Invoke(this, new ReminderEventArgs
        {
            Kind = ReminderKind.EyeBreak,
            Title = "护眼休息",
            Body = "把视线移到约 6 米外，缓慢、完整地眨眼。",
            DurationSeconds = settings.EyeBreakSeconds,
        });
    }

    private void EvaluateLatestWater(DateTime now, DateTime? suppressDate)
    {
        var settings = _store.Settings;
        var checkpoint = ScheduleCalculator.LatestCheckpoint(now, settings);
        if (checkpoint is null)
        {
            return;
        }

        var state = _store.Data.ReminderState;
        if (checkpoint.Identifier == state.LastWaterCheckpointId)
        {
            return;
        }

        state.LastWaterCheckpointId = checkpoint.Identifier;
        _store.CommitReminderState();
        if (checkpoint.Kind == WaterCheckpointKind.Progress && SameMinute(checkpoint.Date, suppressDate))
        {
            return;
        }

        var total = _store.TodayTotal;
        if (total >= settings.DailyGoalMl)
        {
            ClearWaterSnooze();
            return;
        }

        switch (checkpoint.Kind)
        {
            case WaterCheckpointKind.Start when total == 0:
                RaiseWater(
                    "上班时间，先喝一杯水",
                    $"今天目标 {settings.DailyGoalMl} ml，先喝 250 ml 开个好头。",
                    250);
                break;
            case WaterCheckpointKind.Final:
                var remaining = Math.Max(0, settings.DailyGoalMl - total);
                if (remaining > 0)
                {
                    RaiseWater(
                        $"今天还差 {remaining} ml",
                        $"下班前目标 {settings.DailyGoalMl} ml，当前已记录 {total} ml。",
                        settings.DailyGoalMl);
                }

                break;
            case WaterCheckpointKind.Progress when total < checkpoint.ExpectedMl:
                var shortfall = checkpoint.ExpectedMl - total;
                RaiseWater(
                    "该补水了",
                    $"按进度应喝 {checkpoint.ExpectedMl} ml，已记录 {total} ml，还差 {shortfall} ml。",
                    checkpoint.ExpectedMl);
                break;
        }
    }

    private void EvaluateWaterSnooze(DateTime now)
    {
        var state = _store.Data.ReminderState;
        if (state.WaterSnoozeUntil is not { } until || until > now)
        {
            return;
        }

        var expected = Math.Max(
            state.WaterSnoozeExpectedMl,
            ScheduleCalculator.ExpectedAmountAt(now, _store.Settings));
        var total = _store.TodayTotal;
        if (total < expected && total < _store.Settings.DailyGoalMl)
        {
            var shortfall = Math.Min(_store.Settings.DailyGoalMl - total, Math.Max(0, expected - total));
            RaiseWater(
                "稍后提醒：该补水了",
                $"今天已记录 {total} ml，按当前进度还差 {shortfall} ml。",
                expected);
        }

        ClearWaterSnooze();
    }

    private void EvaluateMovementSnooze(DateTime now)
    {
        var state = _store.Data.ReminderState;
        if (state.MovementSnoozeUntil is not { } until || until > now)
        {
            return;
        }

        if (_store.Settings.MovementRemindersEnabled && IdleTimeService.GetIdleSeconds() < 180)
        {
            var total = _store.TodayTotal;
            var expected = ScheduleCalculator.ExpectedAmountAt(now, _store.Settings);
            RaiseMovement(Math.Max(0, expected - total), recordDue: false);
        }

        state.MovementSnoozeUntil = null;
        _store.CommitReminderState();
    }

    private void RaiseWater(string title, string body, int expectedMl)
    {
        ReminderRaised?.Invoke(this, new ReminderEventArgs
        {
            Kind = ReminderKind.Water,
            Title = title,
            Body = body,
            ExpectedMl = expectedMl,
            SnoozeMinutes = _store.Settings.WaterSnoozeMinutes,
        });
    }

    private void RaiseMovement(int shortfall, bool recordDue)
    {
        var breakMinutes = _store.Settings.MovementBreakMinutes;
        if (recordDue)
        {
            _store.RecordWellnessDue("movement");
        }

        const string movementText = "先离开椅子走动，再放松肩颈和腰部。";
        ReminderRaised?.Invoke(this, new ReminderEventArgs
        {
            Kind = ReminderKind.MovementPrompt,
            Title = $"现在站起来 · 活动 {breakMinutes} 分钟",
            Body = shortfall > 0 ? $"{movementText} 饮水进度还差 {shortfall} ml。" : movementText,
            DurationSeconds = breakMinutes * 60,
            SnoozeMinutes = _store.Settings.MovementSnoozeMinutes,
            WaterShortfallMl = shortfall,
        });
    }

    private void ClearWaterSnooze()
    {
        var state = _store.Data.ReminderState;
        if (state.WaterSnoozeUntil is null && state.WaterSnoozeExpectedMl == 0)
        {
            return;
        }

        state.WaterSnoozeUntil = null;
        state.WaterSnoozeExpectedMl = 0;
        _store.CommitReminderState();
    }

    private static bool SameMinute(DateTime first, DateTime? second) =>
        second is not null &&
        first.Year == second.Value.Year &&
        first.Month == second.Value.Month &&
        first.Day == second.Value.Day &&
        first.Hour == second.Value.Hour &&
        first.Minute == second.Value.Minute;

    private static string TimeText(DateTime date, DateTime now) =>
        date.Date == now.Date
            ? date.ToString("HH:mm", CultureInfo.InvariantCulture)
            : $"明天 {date:HH:mm}";
}
