namespace WaterReminder.Core.Models;

public sealed class AppSettings
{
    public int DailyGoalMl { get; set; } = 2000;
    public int CupCapacityMl { get; set; } = 1000;
    public int MarkMl { get; set; } = 850;

    public int ActiveStartMinute { get; set; } = 8 * 60 + 30;
    public int LunchStartMinute { get; set; } = 12 * 60;
    public int AfternoonStartMinute { get; set; } = 13 * 60 + 30;
    public int ActiveEndMinute { get; set; } = 18 * 60;

    public int WaterIntervalMinutes { get; set; } = 60;
    public int WaterSnoozeMinutes { get; set; } = 15;
    public int EyeIntervalMinutes { get; set; } = 20;
    public int EyeBreakSeconds { get; set; } = 50;
    public int MovementIntervalMinutes { get; set; } = 60;
    public int MovementBreakMinutes { get; set; } = 5;
    public int MovementSnoozeMinutes { get; set; } = 10;

    public bool EyeRemindersEnabled { get; set; } = true;
    public bool MovementRemindersEnabled { get; set; } = true;
    public bool SoundEnabled { get; set; } = true;
    public bool ShowInTaskbar { get; set; } = true;
    public bool LaunchAtLogin { get; set; }

    public AppSettings Clone() => (AppSettings)MemberwiseClone();

    public string? Validate()
    {
        if (DailyGoalMl is < 250 or > 10000)
        {
            return "每日目标需在 250–10000 ml 之间。";
        }

        if (CupCapacityMl is < 100 or > 5000)
        {
            return "水杯容量需在 100–5000 ml 之间。";
        }

        if (MarkMl < 50 || MarkMl >= CupCapacityMl)
        {
            return "标记刻度需不小于 50 ml，并小于水杯容量。";
        }

        if (ActiveStartMinute < 0 || ActiveEndMinute >= 24 * 60 ||
            ActiveStartMinute >= LunchStartMinute ||
            LunchStartMinute >= AfternoonStartMinute ||
            AfternoonStartMinute >= ActiveEndMinute ||
            LunchStartMinute - ActiveStartMinute < 30 ||
            ActiveEndMinute - AfternoonStartMinute < 30)
        {
            return "工作时段需按“上午开始＜午休开始＜下午开始＜下班”设置，且每段至少 30 分钟。";
        }

        if (WaterIntervalMinutes is < 15 or > 240)
        {
            return "饮水检查间隔需在 15–240 分钟之间。";
        }

        if (WaterSnoozeMinutes is < 5 or > 120)
        {
            return "饮水稍后提醒需在 5–120 分钟之间。";
        }

        if (EyeIntervalMinutes is < 10 or > 60)
        {
            return "护眼间隔需在 10–60 分钟之间。";
        }

        if (EyeBreakSeconds is < 20 or > 180)
        {
            return "护眼时长需在 20–180 秒之间。";
        }

        if (MovementIntervalMinutes is < 30 or > 180)
        {
            return "久坐间隔需在 30–180 分钟之间。";
        }

        if (MovementBreakMinutes is < 1 or > 30)
        {
            return "活动时长需在 1–30 分钟之间。";
        }

        if (MovementSnoozeMinutes is < 5 or > 60)
        {
            return "久坐稍后提醒需在 5–60 分钟之间。";
        }

        return null;
    }
}
