using System.Globalization;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Animation;

namespace WaterReminder.WindowsApp.Controls;

public sealed class BottleControl : FrameworkElement
{
    private const double DesignWidth = 150;
    private const double DesignHeight = 250;

    private static readonly DependencyProperty DisplayedFractionProperty = DependencyProperty.Register(
        nameof(DisplayedFraction),
        typeof(double),
        typeof(BottleControl),
        new FrameworkPropertyMetadata(0d, FrameworkPropertyMetadataOptions.AffectsRender));

    private static readonly Brush BodyShadowBrush = Solid(105, 3, 12, 21);
    private static readonly Brush GlassBrush = Gradient(
        Color.FromArgb(92, 74, 111, 143),
        Color.FromArgb(46, 39, 65, 91),
        new Point(0, 0),
        new Point(1, 1));
    private static readonly Brush WaterBrush = Gradient(
        Color.FromArgb(235, 103, 229, 236),
        Color.FromArgb(232, 42, 165, 182),
        new Point(0, 0),
        new Point(0, 1));
    private static readonly Brush CapBrush = Gradient(
        Color.FromArgb(255, 31, 51, 61),
        Color.FromArgb(255, 19, 34, 43),
        new Point(0, 0),
        new Point(0, 1));
    private static readonly Brush NozzleBrush = Gradient(
        Color.FromArgb(245, 103, 127, 137),
        Color.FromArgb(245, 70, 91, 101),
        new Point(0, 0),
        new Point(0, 1));
    private static readonly Brush WarmWhiteBrush = Solid(240, 246, 244, 237);
    private static readonly Brush BubbleBrush = Solid(88, 232, 252, 252);
    private static readonly Pen BodyOutlinePen = Stroke(118, 187, 211, 224, 2.1);
    private static readonly Pen InnerOutlinePen = Stroke(42, 232, 247, 249, 1.0);
    private static readonly Pen FaintLinePen = Stroke(100, 223, 235, 240, 1.1);
    private static readonly Pen HighlightPen = Stroke(100, 235, 247, 248, 2.2);
    private static readonly Pen HandlePen = Stroke(245, 27, 45, 55, 7.2);
    private static readonly Pen WaterSurfacePen = Stroke(225, 111, 239, 241, 1.6);
    private static readonly Geometry HandleGeometry = Curve(
        new Point(36, 67),
        new Point(41, 29),
        new Point(109, 29),
        new Point(114, 67));
    private static readonly Geometry HighlightGeometry = Curve(
        new Point(43, 219),
        new Point(38, 178),
        new Point(42, 130),
        new Point(48, 114));

    private int _amountMl;
    private int _capacityMl = 1000;
    private int _markMl = 850;

    public BottleControl()
    {
        Loaded += BottleControl_Loaded;
    }

    public int AmountMl
    {
        get => _amountMl;
        set
        {
            var next = Math.Max(0, value);
            if (_amountMl == next)
            {
                return;
            }

            _amountMl = next;
            UpdateDisplayedFraction(animate: true);
        }
    }

    public int CapacityMl
    {
        get => _capacityMl;
        set
        {
            var next = Math.Max(1, value);
            if (_capacityMl == next)
            {
                return;
            }

            _capacityMl = next;
            UpdateDisplayedFraction(animate: true);
        }
    }

    public int MarkMl
    {
        get => _markMl;
        set
        {
            _markMl = Math.Max(0, value);
            InvalidateVisual();
        }
    }

    private double DisplayedFraction
    {
        get => (double)GetValue(DisplayedFractionProperty);
        set => SetValue(DisplayedFractionProperty, value);
    }

    protected override Size MeasureOverride(Size availableSize) => new(DesignWidth, DesignHeight);

    protected override void OnRender(DrawingContext drawingContext)
    {
        base.OnRender(drawingContext);
        if (ActualWidth <= 0 || ActualHeight <= 0)
        {
            return;
        }

        var scaleX = ActualWidth / DesignWidth;
        var scaleY = ActualHeight / DesignHeight;
        drawingContext.PushTransform(new ScaleTransform(scaleX, scaleY));

        var body = new Rect(28, 96, 94, 145);
        var inner = new Rect(32, 100, 86, 137);
        var bodyGeometry = new RectangleGeometry(body, 22, 22);
        var innerGeometry = new RectangleGeometry(inner, 18, 18);

        drawingContext.DrawRoundedRectangle(BodyShadowBrush, null, new Rect(30, 100, 94, 145), 22, 22);
        drawingContext.DrawRoundedRectangle(GlassBrush, InnerOutlinePen, body, 22, 22);

        drawingContext.PushClip(innerGeometry);
        var fraction = Math.Clamp(DisplayedFraction, 0, 1);
        var fillHeight = Math.Max(0, inner.Height * fraction);
        if (fillHeight > 0.5)
        {
            var waterTop = inner.Bottom - fillHeight;
            drawingContext.DrawRectangle(WaterBrush, null, new Rect(inner.Left, waterTop, inner.Width, fillHeight + 1));
            DrawWaterSurface(drawingContext, inner, waterTop);

            if (fillHeight > 34)
            {
                drawingContext.DrawEllipse(BubbleBrush, null, new Point(inner.Left + 23, inner.Bottom - 20), 2.6, 2.6);
            }

            if (fillHeight > 72)
            {
                drawingContext.DrawEllipse(BubbleBrush, null, new Point(inner.Right - 23, inner.Bottom - 52), 1.8, 1.8);
            }
        }

        drawingContext.Pop();
        drawingContext.DrawRoundedRectangle(null, BodyOutlinePen, body, 22, 22);
        drawingContext.DrawGeometry(null, HighlightPen, HighlightGeometry);

        for (var index = 1; index <= 4; index++)
        {
            var y = inner.Bottom - inner.Height * index / 5d;
            drawingContext.DrawLine(FaintLinePen, new Point(body.Right - 21, y), new Point(body.Right - 10, y));
        }

        if (MarkMl > 0 && MarkMl < CapacityMl)
        {
            var markFraction = Math.Clamp(MarkMl / (double)CapacityMl, 0, 1);
            var markY = inner.Bottom - inner.Height * markFraction;
            drawingContext.DrawLine(Stroke(205, 246, 244, 237, 1.35), new Point(body.Right - 34, markY), new Point(body.Right - 10, markY));
            DrawRightAlignedText(
                drawingContext,
                MarkMl.ToString(CultureInfo.InvariantCulture),
                body.Right - 39,
                markY - 8,
                11,
                WarmWhiteBrush,
                FontWeights.SemiBold);
        }

        drawingContext.DrawGeometry(null, HandlePen, HandleGeometry);
        drawingContext.DrawRoundedRectangle(NozzleBrush, InnerOutlinePen, new Rect(59, 47, 32, 27), 9, 9);
        drawingContext.DrawRoundedRectangle(BodyShadowBrush, null, new Rect(23, 69, 106, 44), 14, 14);
        drawingContext.DrawRoundedRectangle(CapBrush, InnerOutlinePen, new Rect(22, 65, 106, 44), 14, 14);
        drawingContext.DrawRoundedRectangle(WarmWhiteBrush, null, new Rect(54, 80, 42, 14), 7, 7);

        drawingContext.Pop();
    }

    private void BottleControl_Loaded(object sender, RoutedEventArgs e) => UpdateDisplayedFraction(animate: false);

    private void UpdateDisplayedFraction(bool animate)
    {
        var target = Math.Clamp(AmountMl / (double)Math.Max(1, CapacityMl), 0, 1);
        if (!animate || !IsLoaded || !SystemParameters.ClientAreaAnimation)
        {
            BeginAnimation(DisplayedFractionProperty, null);
            DisplayedFraction = target;
            return;
        }

        var animation = new DoubleAnimation
        {
            From = DisplayedFraction,
            To = target,
            Duration = TimeSpan.FromMilliseconds(520),
            EasingFunction = new CubicEase { EasingMode = EasingMode.EaseOut },
            FillBehavior = FillBehavior.HoldEnd,
        };
        BeginAnimation(DisplayedFractionProperty, animation, HandoffBehavior.SnapshotAndReplace);
    }

    private static void DrawWaterSurface(DrawingContext context, Rect inner, double waterTop)
    {
        var surface = new StreamGeometry();
        using (var geometry = surface.Open())
        {
            geometry.BeginFigure(new Point(inner.Left + 1, waterTop), isFilled: false, isClosed: false);
            geometry.BezierTo(
                new Point(inner.Left + inner.Width * 0.32, waterTop - 1.2),
                new Point(inner.Left + inner.Width * 0.66, waterTop + 1.2),
                new Point(inner.Right - 1, waterTop),
                isStroked: true,
                isSmoothJoin: true);
        }

        surface.Freeze();
        context.DrawGeometry(null, WaterSurfacePen, surface);
    }

    private void DrawRightAlignedText(
        DrawingContext context,
        string text,
        double rightX,
        double y,
        double size,
        Brush brush,
        FontWeight weight)
    {
        var formatted = FormatText(text, size, brush, weight);
        context.DrawText(formatted, new Point(rightX - formatted.WidthIncludingTrailingWhitespace, y));
    }

    private FormattedText FormatText(string text, double size, Brush brush, FontWeight weight) =>
        new(
            text,
            CultureInfo.GetCultureInfo("zh-CN"),
            FlowDirection.LeftToRight,
            new Typeface(new FontFamily("Segoe UI, Microsoft YaHei UI"), FontStyles.Normal, weight, FontStretches.Normal),
            size,
            brush,
            VisualTreeHelper.GetDpi(this).PixelsPerDip);

    private static Brush Solid(byte alpha, byte red, byte green, byte blue)
    {
        var brush = new SolidColorBrush(Color.FromArgb(alpha, red, green, blue));
        brush.Freeze();
        return brush;
    }

    private static Brush Gradient(Color start, Color end, Point startPoint, Point endPoint)
    {
        var brush = new LinearGradientBrush
        {
            StartPoint = startPoint,
            EndPoint = endPoint,
        };
        brush.GradientStops.Add(new GradientStop(start, 0));
        brush.GradientStops.Add(new GradientStop(end, 1));
        brush.Freeze();
        return brush;
    }

    private static Pen Stroke(byte alpha, byte red, byte green, byte blue, double thickness)
    {
        var pen = new Pen(Solid(alpha, red, green, blue), thickness)
        {
            StartLineCap = PenLineCap.Round,
            EndLineCap = PenLineCap.Round,
            LineJoin = PenLineJoin.Round,
        };
        pen.Freeze();
        return pen;
    }

    private static Geometry Curve(Point start, Point control1, Point control2, Point end)
    {
        var geometry = new StreamGeometry();
        using (var context = geometry.Open())
        {
            context.BeginFigure(start, isFilled: false, isClosed: false);
            context.BezierTo(control1, control2, end, isStroked: true, isSmoothJoin: true);
        }

        geometry.Freeze();
        return geometry;
    }
}
