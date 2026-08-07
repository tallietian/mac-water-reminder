using System.Windows;
using System.Windows.Media;
using System.Windows.Threading;

namespace WaterReminder.WindowsApp;

internal enum OverlayMode
{
    None,
    Water,
    Eye,
    MovementPrompt,
    MovementBreak,
}

public partial class RestOverlayWindow : Window
{
    private readonly DispatcherTimer _timer;
    private DateTime _endTime;
    private int _durationSeconds = 1;
    private OverlayMode _mode;
    private Action<bool>? _completion;
    private Action? _primaryAction;
    private Action? _secondaryAction;

    public RestOverlayWindow()
    {
        InitializeComponent();
        _timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        _timer.Tick += Timer_Tick;
    }

    public void ShowWater(
        string title,
        string body,
        int snoozeMinutes,
        Action openAction,
        Action snoozeAction)
    {
        if (_mode is not (OverlayMode.None or OverlayMode.Water))
        {
            return;
        }

        Configure(
            OverlayMode.Water,
            "水",
            title,
            body,
            60,
            primaryTitle: "打开记录",
            secondaryTitle: $"稍后 {snoozeMinutes} 分钟",
            dismissTitle: "关闭",
            primaryAction: openAction,
            secondaryAction: snoozeAction);
    }

    public void ShowEye(int durationSeconds, bool isTest, Action<bool> completion)
    {
        if (_mode is not (OverlayMode.None or OverlayMode.Eye or OverlayMode.Water))
        {
            return;
        }

        Configure(
            OverlayMode.Eye,
            "眼",
            isTest ? "测试：护眼休息" : "护眼休息",
            "把视线移到约 6 米外，缓慢、完整地眨眼。",
            Math.Max(isTest ? 5 : 20, durationSeconds),
            dismissTitle: "跳过",
            completion: completion);
    }

    public void ShowMovementPrompt(
        int breakDurationSeconds,
        int snoozeMinutes,
        int waterShortfallMl,
        bool isTest,
        Action startAction,
        Action snoozeAction)
    {
        if (_mode == OverlayMode.MovementBreak)
        {
            return;
        }

        var durationText = isTest
            ? $"完成 {Math.Max(5, breakDurationSeconds)} 秒活动提醒测试。"
            : $"离开椅子，开始 {Math.Max(1, breakDurationSeconds / 60)} 分钟活动。";
        if (waterShortfallMl > 0)
        {
            durationText += $" 饮水进度还差 {waterShortfallMl} ml。";
        }

        Configure(
            OverlayMode.MovementPrompt,
            "人",
            isTest ? "测试：现在站起来" : "现在站起来",
            durationText,
            60,
            primaryTitle: isTest ? $"开始 {breakDurationSeconds} 秒" : $"开始 {Math.Max(1, breakDurationSeconds / 60)} 分钟",
            secondaryTitle: $"稍后 {snoozeMinutes} 分钟",
            dismissTitle: "跳过",
            primaryAction: startAction,
            secondaryAction: snoozeAction);
    }

    public void ShowMovementBreak(int durationSeconds, bool isTest, Action<bool> completion)
    {
        Configure(
            OverlayMode.MovementBreak,
            "走",
            isTest ? "测试：正在活动" : "正在活动",
            "继续走动，轻轻放松肩颈和腰部。",
            Math.Max(isTest ? 5 : 60, durationSeconds),
            dismissTitle: "提前结束",
            completion: completion);
    }

    public void DismissOverlay() => Finish(completed: false);

    protected override void OnClosed(EventArgs e)
    {
        _timer.Stop();
        _timer.Tick -= Timer_Tick;
        base.OnClosed(e);
    }

    private void Configure(
        OverlayMode mode,
        string symbol,
        string title,
        string detail,
        int durationSeconds,
        string? primaryTitle = null,
        string? secondaryTitle = null,
        string dismissTitle = "跳过",
        Action? primaryAction = null,
        Action? secondaryAction = null,
        Action<bool>? completion = null)
    {
        if (_mode != OverlayMode.None)
        {
            Finish(completed: false);
        }

        _mode = mode;
        _completion = completion;
        _primaryAction = primaryAction;
        _secondaryAction = secondaryAction;
        _durationSeconds = Math.Max(1, durationSeconds);
        _endTime = DateTime.Now.AddSeconds(_durationSeconds);

        SymbolText.Text = symbol;
        TitleText.Text = title;
        DetailText.Text = detail;
        ApplyModeAppearance(mode);
        CountdownProgress.Maximum = _durationSeconds;
        CountdownProgress.Value = _durationSeconds;
        PrimaryButton.Content = primaryTitle ?? string.Empty;
        PrimaryButton.Visibility = primaryTitle is null ? Visibility.Collapsed : Visibility.Visible;
        SecondaryButton.Content = secondaryTitle ?? string.Empty;
        SecondaryButton.Visibility = secondaryTitle is null ? Visibility.Collapsed : Visibility.Visible;
        DismissButton.Content = dismissTitle;

        PositionWindow();
        UpdateCountdown();
        if (!IsVisible)
        {
            Show();
        }

        _timer.Start();
    }

    private void PositionWindow()
    {
        var area = SystemParameters.WorkArea;
        Left = Math.Max(area.Left + 12, area.Right - Width - 20);
        Top = Math.Max(area.Top + 12, area.Bottom - Height - 20);
    }

    private void Timer_Tick(object? sender, EventArgs e) => UpdateCountdown();

    private void UpdateCountdown()
    {
        var seconds = Math.Max(0, (int)Math.Ceiling((_endTime - DateTime.Now).TotalSeconds));
        CountdownProgress.Value = Math.Min(_durationSeconds, seconds);
        CountdownText.Text = _mode == OverlayMode.MovementBreak && seconds >= 60
            ? $"{seconds / 60:00}:{seconds % 60:00}"
            : $"{seconds} 秒";
        if (seconds <= 0)
        {
            Finish(_mode is OverlayMode.Eye or OverlayMode.MovementBreak);
        }
    }

    private void ApplyModeAppearance(OverlayMode mode)
    {
        var appearance = mode switch
        {
            OverlayMode.Water => (Label: "饮水提醒", Red: (byte)99, Green: (byte)226, Blue: (byte)234),
            OverlayMode.Eye => (Label: "护眼休息", Red: (byte)125, Green: (byte)233, Blue: (byte)200),
            OverlayMode.MovementPrompt or OverlayMode.MovementBreak => (Label: "起身活动", Red: (byte)255, Green: (byte)181, Blue: (byte)107),
            _ => (Label: "健康提醒", Red: (byte)99, Green: (byte)226, Blue: (byte)234),
        };

        var accent = new SolidColorBrush(Color.FromRgb(appearance.Red, appearance.Green, appearance.Blue));
        var softAccent = new SolidColorBrush(Color.FromArgb(34, appearance.Red, appearance.Green, appearance.Blue));
        var subtleAccent = new SolidColorBrush(Color.FromArgb(72, appearance.Red, appearance.Green, appearance.Blue));
        var borderAccent = new SolidColorBrush(Color.FromArgb(104, appearance.Red, appearance.Green, appearance.Blue));

        ModeLabelText.Text = appearance.Label;
        ModeLabelText.Foreground = accent;
        SymbolText.Foreground = accent;
        CountdownText.Foreground = accent;
        CountdownProgress.Foreground = accent;
        AccentRail.Background = accent;
        SymbolBadge.Background = softAccent;
        SymbolBadge.BorderBrush = subtleAccent;
        CountdownBadge.Background = softAccent;
        CountdownBadge.BorderBrush = subtleAccent;
        CardBorder.BorderBrush = borderAccent;
    }

    private void PrimaryButton_Click(object sender, RoutedEventArgs e)
    {
        var action = _primaryAction;
        Finish(completed: false);
        action?.Invoke();
    }

    private void SecondaryButton_Click(object sender, RoutedEventArgs e)
    {
        var action = _secondaryAction;
        Finish(completed: false);
        action?.Invoke();
    }

    private void DismissButton_Click(object sender, RoutedEventArgs e) => Finish(completed: false);

    private void Finish(bool completed)
    {
        if (_mode == OverlayMode.None)
        {
            return;
        }

        _timer.Stop();
        Hide();
        var completion = _completion;
        _mode = OverlayMode.None;
        _completion = null;
        _primaryAction = null;
        _secondaryAction = null;
        completion?.Invoke(completed);
    }
}
