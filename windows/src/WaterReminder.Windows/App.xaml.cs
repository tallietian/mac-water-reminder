using System.Media;
using System.Windows;
using System.Windows.Interop;
using WaterReminder.Core.Services;
using WaterReminder.WindowsApp.Services;

namespace WaterReminder.WindowsApp;

public partial class App : Application
{
    private SingleInstanceService? _singleInstance;
    private LocalStore? _store;
    private ReminderScheduler? _scheduler;
    private TrayIconService? _trayIcon;
    private MainWindow? _mainWindow;
    private RestOverlayWindow? _overlayWindow;
    private bool _isQuitting;

    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        _singleInstance = new SingleInstanceService();
        if (!_singleInstance.IsPrimaryInstance)
        {
            _singleInstance.RequestPrimaryWindow();
            Shutdown();
            return;
        }

        _store = new LocalStore();
        _scheduler = new ReminderScheduler(_store);
        _overlayWindow = new RestOverlayWindow();
        _mainWindow = new MainWindow(_store, _scheduler, _singleInstance.ShowMessageId);
        MainWindow = _mainWindow;
        _ = new WindowInteropHelper(_mainWindow).EnsureHandle();

        _trayIcon = new TrayIconService(
            OpenMainWindow,
            () => _store.AddWater(250),
            ShowTestReminder,
            QuitApplication);

        _store.Changed += Store_Changed;
        _scheduler.ReminderRaised += Scheduler_ReminderRaised;
        UpdateTrayProgress();
        _scheduler.Start();

        var startInBackground = e.Args.Any(argument =>
            string.Equals(argument, "--background", StringComparison.OrdinalIgnoreCase));
        if (!startInBackground)
        {
            OpenMainWindow();
        }
    }

    protected override void OnExit(ExitEventArgs e)
    {
        if (_store is not null)
        {
            _store.Changed -= Store_Changed;
        }

        if (_scheduler is not null)
        {
            _scheduler.ReminderRaised -= Scheduler_ReminderRaised;
            _scheduler.Dispose();
        }

        _trayIcon?.Dispose();
        _singleInstance?.Dispose();
        base.OnExit(e);
    }

    internal void OpenMainWindow()
    {
        if (_mainWindow is null || _store is null)
        {
            return;
        }

        if (!Dispatcher.CheckAccess())
        {
            Dispatcher.Invoke(OpenMainWindow);
            return;
        }

        _mainWindow.ShowInTaskbar = _store.Settings.ShowInTaskbar;
        if (!_mainWindow.IsVisible)
        {
            _mainWindow.Show();
        }

        if (_mainWindow.WindowState == WindowState.Minimized)
        {
            _mainWindow.WindowState = WindowState.Normal;
        }

        _mainWindow.Activate();
    }

    internal void ShowTestReminder(ReminderKind kind)
    {
        if (_scheduler is null)
        {
            return;
        }

        HandleReminder(_scheduler.CreateTestReminder(kind));
    }

    internal void QuitApplication()
    {
        if (_isQuitting)
        {
            return;
        }

        _isQuitting = true;
        _overlayWindow?.DismissOverlay();
        _overlayWindow?.Close();
        _mainWindow?.AllowClose();
        _mainWindow?.Close();
        Shutdown();
    }

    private void Store_Changed(object? sender, EventArgs e) => UpdateTrayProgress();

    private void Scheduler_ReminderRaised(object? sender, ReminderEventArgs e)
    {
        if (!Dispatcher.CheckAccess())
        {
            Dispatcher.Invoke(() => HandleReminder(e));
            return;
        }

        HandleReminder(e);
    }

    private void HandleReminder(ReminderEventArgs reminder)
    {
        if (_store is null || _scheduler is null || _overlayWindow is null)
        {
            return;
        }

        if (_store.Settings.SoundEnabled)
        {
            SystemSounds.Asterisk.Play();
        }

        switch (reminder.Kind)
        {
            case ReminderKind.EyeBreak:
                _overlayWindow.ShowEye(reminder.DurationSeconds, reminder.IsTest, completed =>
                {
                    if (completed && !reminder.IsTest)
                    {
                        _store.RecordWellnessCompletion("eye");
                    }
                });
                break;

            case ReminderKind.MovementPrompt:
                _trayIcon?.ShowBalloon(reminder.Title, reminder.Body);
                _overlayWindow.ShowMovementPrompt(
                    reminder.DurationSeconds,
                    reminder.SnoozeMinutes,
                    reminder.WaterShortfallMl,
                    reminder.IsTest,
                    startAction: () => _overlayWindow.ShowMovementBreak(
                        reminder.DurationSeconds,
                        reminder.IsTest,
                        completed =>
                        {
                            if (completed && !reminder.IsTest)
                            {
                                _store.RecordWellnessCompletion("movement");
                            }
                        }),
                    snoozeAction: () =>
                    {
                        if (!reminder.IsTest)
                        {
                            _scheduler.SnoozeMovement();
                        }
                    });
                break;

            case ReminderKind.Water:
                _trayIcon?.ShowBalloon(reminder.Title, reminder.Body);
                _overlayWindow.ShowWater(
                    reminder.Title,
                    reminder.Body,
                    reminder.SnoozeMinutes,
                    OpenMainWindow,
                    () =>
                    {
                        if (!reminder.IsTest)
                        {
                            _scheduler.SnoozeWater(reminder.ExpectedMl);
                        }
                    });
                break;
        }
    }

    private void UpdateTrayProgress()
    {
        if (_store is null || _trayIcon is null)
        {
            return;
        }

        if (!Dispatcher.CheckAccess())
        {
            Dispatcher.Invoke(UpdateTrayProgress);
            return;
        }

        var goal = Math.Max(1, _store.Settings.DailyGoalMl);
        var total = _store.TodayTotal;
        _trayIcon.UpdateProgress(total / (double)goal, total >= goal);
    }
}
