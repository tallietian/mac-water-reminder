using WaterReminder.Core.Models;
using WaterReminder.Core.Services;

var failures = new List<string>();

void Check(bool condition, string message)
{
    if (!condition)
    {
        failures.Add(message);
    }
}

var settings = new AppSettings();
Check(settings.Validate() is null, "默认设置应通过验证");
settings.MarkMl = settings.CupCapacityMl;
Check(settings.Validate() is not null, "刻度等于容量时应拒绝");
settings.MarkMl = 850;
settings.AfternoonStartMinute = 11 * 60 + 30;
Check(settings.Validate() is not null, "下午开始早于午休开始时应拒绝");
settings.AfternoonStartMinute = 13 * 60 + 30;
settings.EyeBreakSeconds = 19;
Check(settings.Validate() is not null, "护眼时长短于 20 秒时应拒绝");
settings.EyeBreakSeconds = 50;

var day = new DateTime(2026, 8, 3, 0, 0, 0, DateTimeKind.Local);
DateTime At(int hour, int minute, int offset = 0) => day.AddDays(offset).AddHours(hour).AddMinutes(minute);

var beforeStart = At(8, 0);
var atStart = At(8, 30);
var firstCheck = At(9, 30);
var lunch = At(12, 30);
var afternoonFirst = At(14, 30);
var lastHourly = At(17, 30);
var finalCheck = At(18, 0);

Check(ScheduleCalculator.LatestCheckpoint(beforeStart, settings) is null, "开始前不应有已到检查点");
Check(ScheduleCalculator.LatestCheckpoint(atStart, settings)?.Kind == WaterCheckpointKind.Start, "08:30 应为开始提醒");
var first = ScheduleCalculator.LatestCheckpoint(firstCheck, settings);
Check(first?.Kind == WaterCheckpointKind.Progress, "09:30 应为进度检查");
Check(first?.ExpectedMl == 250, "09:30 计划水量应为 250 ml");
Check(ScheduleCalculator.ExpectedAmountAt(lastHourly, settings) == 1875, "17:30 计划水量应为 1875 ml");
Check(ScheduleCalculator.ExpectedAmountAt(finalCheck, settings) == 2000, "18:00 计划水量应为完整目标");
Check(ScheduleCalculator.LatestCheckpoint(finalCheck, settings)?.Kind == WaterCheckpointKind.Final, "18:00 应为最终检查");
Check(ScheduleCalculator.NextCheckpointDate(beforeStart, settings) == atStart, "08:00 的下一提醒应是 08:30");
Check(ScheduleCalculator.NextCheckpointDate(atStart, settings) == firstCheck, "08:30 后下一检查应是 09:30");
Check(ScheduleCalculator.ExpectedAmountAt(lunch, settings) == 875, "午休期间饮水进度应停在 875 ml");
Check(ScheduleCalculator.NextCheckpointDate(At(11, 31), settings) == afternoonFirst, "午休应跳过到 14:30");
Check(ScheduleCalculator.NextCheckpointDate(At(17, 31), settings) == finalCheck, "17:31 的下一检查应为 18:00");
Check(ScheduleCalculator.NextCheckpointDate(finalCheck, settings) == At(8, 30, 1), "18:00 后下一检查应为次日 08:30");

Check(ScheduleCalculator.TotalActiveMinutes(settings) == 480, "两段工作时间合计应为 480 分钟");
Check(ScheduleCalculator.ActiveMinutesElapsed(afternoonFirst, settings) == 270, "14:30 应累计 270 个工作分钟");
Check(!ScheduleCalculator.IsInsideWorkSession(lunch, settings), "午休不属于工作时段");
Check(ScheduleCalculator.IsInsideWorkSession(At(14, 0), settings), "14:00 应属于下午工作时段");
Check(ScheduleCalculator.NextEyeReminderDate(atStart, settings) == At(8, 50), "上午第一次护眼应为 08:50");
Check(ScheduleCalculator.LatestEyeReminderDate(At(8, 50), settings) == At(8, 50), "08:50 应识别为护眼提醒点");
Check(ScheduleCalculator.NextEyeReminderDate(At(11, 51), settings) == At(13, 50), "护眼提醒应跳过午休");
Check(ScheduleCalculator.LatestMovementReminderDate(firstCheck, settings) == firstCheck, "09:30 应识别为起身提醒点");
Check(ScheduleCalculator.NextMovementReminderDate(At(11, 31), settings) == afternoonFirst, "起身提醒应跳过午休");
Check(ScheduleCalculator.LastSevenDateKeys(day).Count == 7, "七日日期序列应始终包含七天");

if (failures.Count == 0)
{
    Console.WriteLine("WaterReminder.CoreTests passed: settings, split schedule, wellness cadence, pace and date sequence");
    return 0;
}

foreach (var failure in failures)
{
    Console.Error.WriteLine($"FAIL: {failure}");
}

Console.Error.WriteLine($"{failures.Count} test(s) failed");
return 1;
