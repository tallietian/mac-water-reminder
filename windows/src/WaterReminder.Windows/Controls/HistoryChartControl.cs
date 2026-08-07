using System.Globalization;
using System.Windows;
using System.Windows.Media;
using WaterReminder.Core.Models;

namespace WaterReminder.WindowsApp.Controls;

public sealed class HistoryChartControl : FrameworkElement
{
    private IReadOnlyList<DaySummary> _days = [];
    private int _goalMl = 2000;

    public IReadOnlyList<DaySummary> Days
    {
        get => _days;
        set
        {
            _days = value ?? [];
            InvalidateVisual();
        }
    }

    public int GoalMl
    {
        get => _goalMl;
        set
        {
            _goalMl = Math.Max(1, value);
            InvalidateVisual();
        }
    }

    protected override Size MeasureOverride(Size availableSize)
    {
        var width = double.IsInfinity(availableSize.Width) ? 380 : availableSize.Width;
        return new Size(Math.Max(300, width), 350);
    }

    protected override void OnRender(DrawingContext context)
    {
        base.OnRender(context);
        if (Days.Count == 0)
        {
            return;
        }

        var width = ActualWidth;
        var chartTop = 38d;
        var chartHeight = Math.Max(160, ActualHeight - 118);
        var columnWidth = Math.Min(52, Math.Max(38, (width - 18) / 7));
        var totalWidth = columnWidth * 7;
        var startX = (width - totalWidth) / 2;
        var barWidth = 25d;
        var trackBrush = new SolidColorBrush(Color.FromArgb(64, 214, 225, 233));
        var trackPen = new Pen(new SolidColorBrush(Color.FromArgb(42, 238, 244, 248)), 1);
        var cyan = new SolidColorBrush(Color.FromArgb(220, 91, 225, 234));
        var cyanMuted = new SolidColorBrush(Color.FromArgb(150, 91, 225, 234));
        var orange = new SolidColorBrush(Color.FromArgb(220, 248, 173, 91));
        var muted = new SolidColorBrush(Color.FromArgb(190, 173, 190, 206));
        var warm = new SolidColorBrush(Color.FromArgb(235, 246, 240, 231));
        var todayKey = Days[^1].DateKey;

        for (var index = 0; index < Math.Min(7, Days.Count); index++)
        {
            var day = Days[index];
            var centerX = startX + columnWidth * index + columnWidth / 2;
            var bar = new Rect(centerX - barWidth / 2, chartTop, barWidth, chartHeight);
            context.DrawRoundedRectangle(trackBrush, trackPen, bar, 8, 8);

            var fraction = Math.Clamp(day.TotalMl / (double)GoalMl, 0, 1);
            if (fraction > 0)
            {
                var inner = new Rect(bar.X + 2.5, bar.Y + 2.5, bar.Width - 5, bar.Height - 5);
                var fill = new Rect(inner.X, inner.Bottom - inner.Height * fraction, inner.Width, inner.Height * fraction);
                context.PushClip(new RectangleGeometry(inner, 6, 6));
                context.DrawRectangle(day.DateKey == todayKey ? cyan : cyanMuted, null, fill);
                context.Pop();
            }

            var totalText = day.TotalMl >= 1000
                ? $"{day.TotalMl / 1000d:0.#}L"
                : day.TotalMl.ToString(CultureInfo.InvariantCulture);
            DrawCenteredText(context, totalText, centerX, chartTop - 23, 10, day.TotalMl >= GoalMl ? cyan : muted, FontWeights.SemiBold);
            DrawCenteredText(context, WeekdayText(day.Date), centerX, bar.Bottom + 8, 11, day.DateKey == todayKey ? warm : muted, day.DateKey == todayKey ? FontWeights.SemiBold : FontWeights.Normal);

            var eyeFraction = day.EyeDue > 0 ? Math.Clamp(day.EyeCompleted / (double)day.EyeDue, 0, 1) : 0;
            var movementFraction = day.MovementDue > 0 ? Math.Clamp(day.MovementCompleted / (double)day.MovementDue, 0, 1) : 0;
            DrawMiniProgress(context, centerX, bar.Bottom + 35, eyeFraction, cyan, trackBrush);
            DrawMiniProgress(context, centerX, bar.Bottom + 46, movementFraction, orange, trackBrush);
        }

        DrawText(context, "护眼", 8, ActualHeight - 28, 10, cyan, FontWeights.SemiBold);
        DrawText(context, "起身", 44, ActualHeight - 28, 10, orange, FontWeights.SemiBold);
    }

    private static string WeekdayText(DateTime date) => date.DayOfWeek switch
    {
        DayOfWeek.Monday => "周一",
        DayOfWeek.Tuesday => "周二",
        DayOfWeek.Wednesday => "周三",
        DayOfWeek.Thursday => "周四",
        DayOfWeek.Friday => "周五",
        DayOfWeek.Saturday => "周六",
        _ => "周日",
    };

    private static void DrawMiniProgress(DrawingContext context, double centerX, double y, double fraction, Brush fill, Brush track)
    {
        var trackRect = new Rect(centerX - 12, y, 24, 4);
        context.DrawRoundedRectangle(track, null, trackRect, 2, 2);
        if (fraction > 0)
        {
            context.DrawRoundedRectangle(fill, null, new Rect(trackRect.X, trackRect.Y, trackRect.Width * fraction, 4), 2, 2);
        }
    }

    private void DrawCenteredText(DrawingContext context, string text, double centerX, double y, double size, Brush brush, FontWeight weight)
    {
        var formatted = MakeText(text, size, brush, weight);
        context.DrawText(formatted, new Point(centerX - formatted.Width / 2, y));
    }

    private void DrawText(DrawingContext context, string text, double x, double y, double size, Brush brush, FontWeight weight)
    {
        context.DrawText(MakeText(text, size, brush, weight), new Point(x, y));
    }

    private FormattedText MakeText(string text, double size, Brush brush, FontWeight weight) => new(
        text,
        CultureInfo.GetCultureInfo("zh-CN"),
        FlowDirection.LeftToRight,
        new Typeface(new FontFamily("Microsoft YaHei UI"), FontStyles.Normal, weight, FontStretches.Normal),
        size,
        brush,
        VisualTreeHelper.GetDpi(this).PixelsPerDip);
}
