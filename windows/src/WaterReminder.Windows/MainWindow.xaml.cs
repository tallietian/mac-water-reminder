using System.Diagnostics;
using System.Globalization;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;
using WaterReminder.Core.Models;
using WaterReminder.Core.Services;
using WaterReminder.WindowsApp.Interop;
using WaterReminder.WindowsApp.Services;

namespace WaterReminder.WindowsApp;

public partial class MainWindow : Window
{
    private readonly LocalStore _store;
    private readonly ReminderScheduler _scheduler;
    private readonly uint _showMessageId;
    private bool _allowClose;

    internal MainWindow(LocalStore store, ReminderScheduler scheduler, uint showMessageId)
    {
        _store = store;
        _scheduler = scheduler;
        _showMessageId = showMessageId;
        InitializeComponent();

        Loaded += MainWindow_Loaded;
        Closing += MainWindow_Closing;
        SourceInitialized += MainWindow_SourceInitialized;
        _store.Changed += Store_Changed;
        _store.SettingsChanged += Store_SettingsChanged;
        ShowInTaskbar = _store.Settings.ShowInTaskbar;
        RefreshSettingsControls();
        RefreshDashboard();
        ShowPage("today");
    }

    internal void AllowClose() => _allowClose = true;

    protected override void OnClosed(EventArgs e)
    {
        _store.Changed -= Store_Changed;
        _store.SettingsChanged -= Store_SettingsChanged;
        base.OnClosed(e);
    }

    private void MainWindow_SourceInitialized(object? sender, EventArgs e)
    {
        var windowHandle = new WindowInteropHelper(this).Handle;
        var source = HwndSource.FromHwnd(windowHandle);
        source?.AddHook(WindowMessageHook);
        ApplyNativeWindowStyle(windowHandle);
    }

    private static void ApplyNativeWindowStyle(nint windowHandle)
    {
        if (!OperatingSystem.IsWindowsVersionAtLeast(10, 0, 22000))
        {
            return;
        }

        const int windowCornerPreferenceAttribute = 33;
        const int roundCorners = 2;
        var preference = roundCorners;
        _ = NativeMethods.DwmSetWindowAttribute(
            windowHandle,
            windowCornerPreferenceAttribute,
            ref preference,
            sizeof(int));
    }

    private nint WindowMessageHook(nint hwnd, int message, nint wParam, nint lParam, ref bool handled)
    {
        if (_showMessageId != 0 && (uint)message == _showMessageId)
        {
            ((App)Application.Current).OpenMainWindow();
            handled = true;
        }

        return 0;
    }

    private void MainWindow_Loaded(object sender, RoutedEventArgs e) => RefreshDashboard();

    private void MainWindow_Closing(object? sender, System.ComponentModel.CancelEventArgs e)
    {
        if (_allowClose)
        {
            return;
        }

        e.Cancel = true;
        Hide();
    }

    private void Store_Changed(object? sender, EventArgs e)
    {
        if (!Dispatcher.CheckAccess())
        {
            Dispatcher.Invoke(RefreshDashboard);
            return;
        }

        RefreshDashboard();
    }

    private void Store_SettingsChanged(object? sender, EventArgs e)
    {
        if (!Dispatcher.CheckAccess())
        {
            Dispatcher.Invoke(RefreshSettingsControls);
            return;
        }

        RefreshSettingsControls();
        ShowInTaskbar = _store.Settings.ShowInTaskbar;
    }

    private void Tab_Checked(object sender, RoutedEventArgs e)
    {
        if (sender is RadioButton { Tag: string page })
        {
            ShowPage(page);
        }
    }

    private void ShowPage(string page)
    {
        if (TodayPage is null || HistoryPage is null || SettingsPage is null)
        {
            return;
        }

        TodayPage.Visibility = page == "today" ? Visibility.Visible : Visibility.Collapsed;
        HistoryPage.Visibility = page == "history" ? Visibility.Visible : Visibility.Collapsed;
        SettingsPage.Visibility = page == "settings" ? Visibility.Visible : Visibility.Collapsed;
        if (page == "history")
        {
            RefreshHistory();
        }
    }

    private void AddWater_Click(object sender, RoutedEventArgs e)
    {
        if (sender is Button { Tag: string amountText } && int.TryParse(amountText, out var amount))
        {
            _store.AddWater(amount);
        }
    }

    private void UndoButton_Click(object sender, RoutedEventArgs e) => _store.UndoLastWaterEntry();

    private void SaveSettings_Click(object sender, RoutedEventArgs e)
    {
        var candidate = ReadSettingsFromControls(out var inputError);
        if (candidate is null)
        {
            SettingsMessageText.Foreground = System.Windows.Media.Brushes.Salmon;
            SettingsMessageText.Text = inputError;
            return;
        }

        var validationError = candidate.Validate();
        if (validationError is not null)
        {
            SettingsMessageText.Foreground = System.Windows.Media.Brushes.Salmon;
            SettingsMessageText.Text = validationError;
            return;
        }

        var startupError = StartupManager.Apply(candidate.LaunchAtLogin);
        if (startupError is not null)
        {
            SettingsMessageText.Foreground = System.Windows.Media.Brushes.Salmon;
            SettingsMessageText.Text = startupError;
            return;
        }

        if (!_store.SaveSettings(candidate))
        {
            SettingsMessageText.Foreground = System.Windows.Media.Brushes.Salmon;
            SettingsMessageText.Text = "设置未保存，请检查输入内容。";
            return;
        }

        ShowInTaskbar = candidate.ShowInTaskbar;
        SettingsMessageText.Foreground = (System.Windows.Media.Brush)FindResource("CyanBrush");
        SettingsMessageText.Text = "设置已保存并应用。";
    }

    private void TestReminder_Click(object sender, RoutedEventArgs e)
    {
        if (sender is not Button { Tag: string type })
        {
            return;
        }

        var kind = type switch
        {
            "eye" => ReminderKind.EyeBreak,
            "movement" => ReminderKind.MovementPrompt,
            _ => ReminderKind.Water,
        };
        ((App)Application.Current).ShowTestReminder(kind);
    }

    private void OpenNotificationSettings_Click(object sender, RoutedEventArgs e)
    {
        try
        {
            Process.Start(new ProcessStartInfo("ms-settings:notifications") { UseShellExecute = true });
        }
        catch (Exception error) when (error is InvalidOperationException or System.ComponentModel.Win32Exception)
        {
            MessageBox.Show($"无法打开通知设置：{error.Message}", "喝水提醒", MessageBoxButton.OK, MessageBoxImage.Warning);
        }
    }

    private void MinimizeWindow_Click(object sender, RoutedEventArgs e) => WindowState = WindowState.Minimized;

    private void CloseWindow_Click(object sender, RoutedEventArgs e) => Close();

    private void QuitButton_Click(object sender, RoutedEventArgs e) => ((App)Application.Current).QuitApplication();

    private void RefreshDashboard()
    {
        var settings = _store.Settings;
        var total = _store.TodayTotal;
        var wellness = _store.TodayWellnessSummary();
        TotalText.Text = $"{total} ml";
        GoalText.Text = $"今日目标 {settings.DailyGoalMl} ml";
        WellnessText.Text = $"今日护眼 {wellness.EyeCompleted}/{wellness.EyeDue} · 起身 {wellness.MovementCompleted}/{wellness.MovementDue}";
        NextReminderText.Text = $"重点提醒 · {_scheduler.NextReminderDescription()}";

        var expected = ScheduleCalculator.ExpectedAmountAt(DateTime.Now, settings);
        PaceText.Text = total >= settings.DailyGoalMl
            ? "今日目标已完成"
            : expected > total
                ? $"比当前计划少 {expected - total} ml"
                : expected == 0
                    ? "工作开始后按进度提醒"
                    : "进度正常";
        var paceBrush = total >= settings.DailyGoalMl
            ? "CyanBrush"
            : expected > total
                ? "AmberBrush"
                : expected == 0
                    ? "MutedBrush"
                    : "CyanBrush";
        PaceText.Foreground = (Brush)FindResource(paceBrush);

        FirstBottle.AmountMl = Math.Min(total, settings.CupCapacityMl);
        FirstBottle.CapacityMl = settings.CupCapacityMl;
        FirstBottle.MarkMl = settings.MarkMl;
        SecondBottle.AmountMl = Math.Clamp(total - settings.CupCapacityMl, 0, settings.CupCapacityMl);
        SecondBottle.CapacityMl = settings.CupCapacityMl;
        SecondBottle.MarkMl = settings.MarkMl;
        AutomationProperties.SetName(FirstBottle, $"第一杯已记录 {FirstBottle.AmountMl} 毫升，容量 {settings.CupCapacityMl} 毫升");
        AutomationProperties.SetName(SecondBottle, $"第二杯已记录 {SecondBottle.AmountMl} 毫升，容量 {settings.CupCapacityMl} 毫升");
        var overflow = Math.Max(0, total - settings.DailyGoalMl);
        OverflowText.Text = overflow > 0 ? $"已超出目标 {overflow} ml" : string.Empty;
        UndoButton.IsEnabled = _store.TodayEntryCount > 0;
        RefreshHistory();
    }

    private void RefreshHistory()
    {
        var days = _store.LastSevenDaySummaries();
        var goal = _store.Settings.DailyGoalMl;
        HistoryChart.Days = days;
        HistoryChart.GoalMl = goal;
        var completedDays = days.Count(day => day.TotalMl >= goal);
        var eyeDue = days.Sum(day => day.EyeDue);
        var eyeCompleted = days.Sum(day => day.EyeCompleted);
        var movementDue = days.Sum(day => day.MovementDue);
        var movementCompleted = days.Sum(day => day.MovementCompleted);
        HistorySummaryText.Text = $"饮水达标 {completedDays}/7 天 · 护眼完成 {eyeCompleted}/{eyeDue} 次 · 起身完成 {movementCompleted}/{movementDue} 次";
    }

    private void RefreshSettingsControls()
    {
        var settings = _store.Settings;
        GoalBox.Text = settings.DailyGoalMl.ToString(CultureInfo.InvariantCulture);
        CapacityBox.Text = settings.CupCapacityMl.ToString(CultureInfo.InvariantCulture);
        MarkBox.Text = settings.MarkMl.ToString(CultureInfo.InvariantCulture);
        StartTimeBox.Text = MinuteText(settings.ActiveStartMinute);
        LunchStartBox.Text = MinuteText(settings.LunchStartMinute);
        AfternoonStartBox.Text = MinuteText(settings.AfternoonStartMinute);
        EndTimeBox.Text = MinuteText(settings.ActiveEndMinute);
        WaterIntervalBox.Text = settings.WaterIntervalMinutes.ToString(CultureInfo.InvariantCulture);
        WaterSnoozeBox.Text = settings.WaterSnoozeMinutes.ToString(CultureInfo.InvariantCulture);
        EyeIntervalBox.Text = settings.EyeIntervalMinutes.ToString(CultureInfo.InvariantCulture);
        EyeBreakBox.Text = settings.EyeBreakSeconds.ToString(CultureInfo.InvariantCulture);
        MovementIntervalBox.Text = settings.MovementIntervalMinutes.ToString(CultureInfo.InvariantCulture);
        MovementBreakBox.Text = settings.MovementBreakMinutes.ToString(CultureInfo.InvariantCulture);
        MovementSnoozeBox.Text = settings.MovementSnoozeMinutes.ToString(CultureInfo.InvariantCulture);
        EyeEnabledCheck.IsChecked = settings.EyeRemindersEnabled;
        MovementEnabledCheck.IsChecked = settings.MovementRemindersEnabled;
        SoundCheck.IsChecked = settings.SoundEnabled;
        TaskbarCheck.IsChecked = settings.ShowInTaskbar;
        LoginCheck.IsChecked = settings.LaunchAtLogin;
    }

    private AppSettings? ReadSettingsFromControls(out string error)
    {
        error = "所有数值字段都必须填写有效的整数。";
        if (!TryReadInt(GoalBox, out var goal) ||
            !TryReadInt(CapacityBox, out var capacity) ||
            !TryReadInt(MarkBox, out var mark) ||
            !TryReadInt(WaterIntervalBox, out var waterInterval) ||
            !TryReadInt(WaterSnoozeBox, out var waterSnooze) ||
            !TryReadInt(EyeIntervalBox, out var eyeInterval) ||
            !TryReadInt(EyeBreakBox, out var eyeBreak) ||
            !TryReadInt(MovementIntervalBox, out var movementInterval) ||
            !TryReadInt(MovementBreakBox, out var movementBreak) ||
            !TryReadInt(MovementSnoozeBox, out var movementSnooze))
        {
            return null;
        }

        error = "工作时间请使用 24 小时制，例如 08:30、13:30。";
        if (!TryReadMinute(StartTimeBox.Text, out var start) ||
            !TryReadMinute(LunchStartBox.Text, out var lunch) ||
            !TryReadMinute(AfternoonStartBox.Text, out var afternoon) ||
            !TryReadMinute(EndTimeBox.Text, out var end))
        {
            return null;
        }

        error = string.Empty;
        return new AppSettings
        {
            DailyGoalMl = goal,
            CupCapacityMl = capacity,
            MarkMl = mark,
            ActiveStartMinute = start,
            LunchStartMinute = lunch,
            AfternoonStartMinute = afternoon,
            ActiveEndMinute = end,
            WaterIntervalMinutes = waterInterval,
            WaterSnoozeMinutes = waterSnooze,
            EyeIntervalMinutes = eyeInterval,
            EyeBreakSeconds = eyeBreak,
            MovementIntervalMinutes = movementInterval,
            MovementBreakMinutes = movementBreak,
            MovementSnoozeMinutes = movementSnooze,
            EyeRemindersEnabled = EyeEnabledCheck.IsChecked == true,
            MovementRemindersEnabled = MovementEnabledCheck.IsChecked == true,
            SoundEnabled = SoundCheck.IsChecked == true,
            ShowInTaskbar = TaskbarCheck.IsChecked == true,
            LaunchAtLogin = LoginCheck.IsChecked == true,
        };
    }

    private static bool TryReadInt(TextBox box, out int value) =>
        int.TryParse(box.Text.Trim(), NumberStyles.Integer, CultureInfo.InvariantCulture, out value);

    private static bool TryReadMinute(string text, out int minute)
    {
        if (TimeSpan.TryParseExact(text.Trim(), [@"h\:mm", @"hh\:mm"], CultureInfo.InvariantCulture, out var time) &&
            time >= TimeSpan.Zero && time < TimeSpan.FromDays(1))
        {
            minute = (int)time.TotalMinutes;
            return true;
        }

        minute = 0;
        return false;
    }

    private static string MinuteText(int minute) => $"{minute / 60:00}:{minute % 60:00}";
}
