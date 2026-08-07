using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using WaterReminder.WindowsApp.Interop;

namespace WaterReminder.WindowsApp.Services;

internal sealed class TrayIconService : IDisposable
{
    private readonly NotifyIcon _notifyIcon;
    private Icon? _progressIcon;

    public TrayIconService(
        Action openAction,
        Action addWaterAction,
        Action<ReminderKind> testReminderAction,
        Action quitAction)
    {
        var menu = new ContextMenuStrip();
        menu.Items.Add("打开喝水提醒", null, (_, _) => openAction());
        menu.Items.Add("快速记录 250 ml", null, (_, _) => addWaterAction());

        var testMenu = new ToolStripMenuItem("测试提醒");
        testMenu.DropDownItems.Add("测试护眼提醒", null, (_, _) => testReminderAction(ReminderKind.EyeBreak));
        testMenu.DropDownItems.Add("测试起身提醒", null, (_, _) => testReminderAction(ReminderKind.MovementPrompt));
        testMenu.DropDownItems.Add("测试饮水提醒", null, (_, _) => testReminderAction(ReminderKind.Water));
        menu.Items.Add(testMenu);
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add("退出喝水提醒", null, (_, _) => quitAction());

        _notifyIcon = new NotifyIcon
        {
            ContextMenuStrip = menu,
            Text = "喝水提醒",
            Visible = true,
        };
        _notifyIcon.MouseClick += (_, eventArgs) =>
        {
            if (eventArgs.Button == MouseButtons.Left)
            {
                openAction();
            }
        };
        _notifyIcon.BalloonTipClicked += (_, _) => openAction();
        UpdateProgress(0, false);
    }

    public void UpdateProgress(double fraction, bool completed)
    {
        var nextIcon = CreateProgressIcon(Math.Clamp(fraction, 0, 1), completed);
        _notifyIcon.Icon = nextIcon;
        _progressIcon?.Dispose();
        _progressIcon = nextIcon;
        _notifyIcon.Text = completed ? "喝水提醒 · 今日已完成" : $"喝水提醒 · {fraction:P0}";
    }

    public void ShowBalloon(string title, string body, bool warning = false)
    {
        _notifyIcon.ShowBalloonTip(
            8000,
            title,
            body,
            warning ? ToolTipIcon.Warning : ToolTipIcon.Info);
    }

    public void Dispose()
    {
        _notifyIcon.Visible = false;
        _notifyIcon.Dispose();
        _progressIcon?.Dispose();
    }

    private static Icon CreateProgressIcon(double fraction, bool completed)
    {
        using var bitmap = new Bitmap(32, 32, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        using (var graphics = Graphics.FromImage(bitmap))
        {
            graphics.SmoothingMode = SmoothingMode.AntiAlias;
            graphics.Clear(Color.Transparent);

            using var outlinePen = new Pen(Color.FromArgb(235, 238, 244, 248), 2.2f);
            using var waterBrush = new SolidBrush(completed
                ? Color.FromArgb(255, 93, 234, 189)
                : Color.FromArgb(245, 85, 221, 233));
            using var capBrush = new SolidBrush(Color.FromArgb(230, 238, 244, 248));

            graphics.FillRoundedRectangle(capBrush, new RectangleF(12, 2, 8, 4), 2);
            var body = new RectangleF(8, 6, 16, 23);
            using var path = RoundedRectangle(body, 5);
            graphics.SetClip(path);
            var fillHeight = Math.Max(2f, (float)(body.Height * fraction));
            graphics.FillRectangle(waterBrush, body.X, body.Bottom - fillHeight, body.Width, fillHeight);
            graphics.ResetClip();
            graphics.DrawPath(outlinePen, path);
        }

        var handle = bitmap.GetHicon();
        try
        {
            using var icon = Icon.FromHandle(handle);
            return (Icon)icon.Clone();
        }
        finally
        {
            NativeMethods.DestroyIcon(handle);
        }
    }

    private static GraphicsPath RoundedRectangle(RectangleF bounds, float radius)
    {
        var diameter = radius * 2;
        var path = new GraphicsPath();
        path.AddArc(bounds.Left, bounds.Top, diameter, diameter, 180, 90);
        path.AddArc(bounds.Right - diameter, bounds.Top, diameter, diameter, 270, 90);
        path.AddArc(bounds.Right - diameter, bounds.Bottom - diameter, diameter, diameter, 0, 90);
        path.AddArc(bounds.Left, bounds.Bottom - diameter, diameter, diameter, 90, 90);
        path.CloseFigure();
        return path;
    }
}

internal static class GraphicsExtensions
{
    public static void FillRoundedRectangle(
        this Graphics graphics,
        Brush brush,
        RectangleF bounds,
        float radius)
    {
        using var path = new GraphicsPath();
        var diameter = radius * 2;
        path.AddArc(bounds.Left, bounds.Top, diameter, diameter, 180, 90);
        path.AddArc(bounds.Right - diameter, bounds.Top, diameter, diameter, 270, 90);
        path.AddArc(bounds.Right - diameter, bounds.Bottom - diameter, diameter, diameter, 0, 90);
        path.AddArc(bounds.Left, bounds.Bottom - diameter, diameter, diameter, 90, 90);
        path.CloseFigure();
        graphics.FillPath(brush, path);
    }
}
