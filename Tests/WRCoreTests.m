#import <Foundation/Foundation.h>
#import "WRCore.h"

static NSInteger failures = 0;

static void WRCheck(BOOL condition, NSString *message) {
    if (!condition) {
        failures++;
        fprintf(stderr, "FAIL: %s\n", message.UTF8String);
    }
}

static NSDate *WRTestDate(NSCalendar *calendar, NSInteger hour, NSInteger minute, NSInteger dayOffset) {
    NSDateComponents *components = [[NSDateComponents alloc] init];
    components.year = 2026;
    components.month = 8;
    components.day = 3 + dayOffset;
    components.hour = hour;
    components.minute = minute;
    return [calendar dateFromComponents:components];
}

int main(void) {
    @autoreleasepool {
        NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
        calendar.timeZone = [NSTimeZone timeZoneWithName:@"Asia/Shanghai"];
        NSString *suiteName = @"com.tallie.waterreminder.tests";
        NSUserDefaults *testDefaults = [[NSUserDefaults alloc] initWithSuiteName:suiteName];
        [testDefaults removePersistentDomainForName:suiteName];
        WRSettings *registeredDefaults = [WRSettings loadFromUserDefaults:testDefaults];
        WRCheck(registeredDefaults.eyeBreakSeconds == 50, @"旧数据缺少护眼时长时应自动采用 50 秒默认值");
        WRCheck(registeredDefaults.showInDock, @"旧数据缺少程序坞设置时应默认显示图标");
        registeredDefaults.eyeBreakSeconds = 75;
        registeredDefaults.showInDock = NO;
        [registeredDefaults saveToUserDefaults:testDefaults];
        WRCheck([WRSettings loadFromUserDefaults:testDefaults].eyeBreakSeconds == 75,
                @"护眼时长保存后应能正确读取");
        WRCheck(![WRSettings loadFromUserDefaults:testDefaults].showInDock,
                @"程序坞显示设置保存后应能正确读取");
        [testDefaults removePersistentDomainForName:suiteName];

        WRSettings *settings = [[WRSettings alloc] init];
        settings.dailyGoalMl = 2000;
        settings.cupCapacityMl = 1000;
        settings.markMl = 850;
        settings.activeStartMinute = 8 * 60 + 30;
        settings.lunchStartMinute = 12 * 60;
        settings.afternoonStartMinute = 13 * 60 + 30;
        settings.activeEndMinute = 18 * 60;
        settings.intervalMinutes = 60;
        settings.snoozeMinutes = 15;
        settings.eyeIntervalMinutes = 20;
        settings.eyeBreakSeconds = 50;
        settings.movementIntervalMinutes = 60;
        settings.movementBreakMinutes = 5;
        settings.movementSnoozeMinutes = 10;
        settings.eyeRemindersEnabled = YES;
        settings.movementRemindersEnabled = YES;
        settings.soundEnabled = YES;

        NSString *validation = nil;
        WRCheck([settings validateWithMessage:&validation], @"默认设置应通过验证");
        settings.markMl = 1000;
        WRCheck(![settings validateWithMessage:&validation], @"刻度等于容量时应拒绝");
        settings.markMl = 850;
        settings.afternoonStartMinute = 11 * 60 + 30;
        WRCheck(![settings validateWithMessage:&validation], @"下午开始早于午休开始时应拒绝");
        settings.afternoonStartMinute = 13 * 60 + 30;
        settings.eyeBreakSeconds = 19;
        WRCheck(![settings validateWithMessage:&validation], @"护眼时长短于 20 秒时应拒绝");
        settings.eyeBreakSeconds = 50;

        NSDate *beforeStart = WRTestDate(calendar, 8, 0, 0);
        NSDate *atStart = WRTestDate(calendar, 8, 30, 0);
        NSDate *firstCheck = WRTestDate(calendar, 9, 30, 0);
        NSDate *lastHourly = WRTestDate(calendar, 17, 30, 0);
        NSDate *finalCheck = WRTestDate(calendar, 18, 0, 0);

        WRCheck(WRLatestCheckpoint(beforeStart, settings, calendar) == nil, @"开始时间前不应有已到检查点");
        WRCheck(WRLatestCheckpoint(atStart, settings, calendar).kind == WRCheckpointKindStart,
                @"08:30 应为开始提醒");
        WRCheckpoint *first = WRLatestCheckpoint(firstCheck, settings, calendar);
        WRCheck(first.kind == WRCheckpointKindProgress, @"09:30 应为进度检查");
        WRCheck(first.expectedMl == 250, @"09:30 计划水量应为 250 ml");
        WRCheck(WRExpectedAmountAtDate(lastHourly, settings, calendar) == 1875,
                @"17:30 计划水量应为 1875 ml");
        WRCheck(WRExpectedAmountAtDate(finalCheck, settings, calendar) == 2000,
                @"18:00 计划水量应为完整目标");
        WRCheck(WRLatestCheckpoint(finalCheck, settings, calendar).kind == WRCheckpointKindFinal,
                @"18:00 应为最终检查");

        NSDate *nextBefore = WRNextCheckpointDate(beforeStart, settings, calendar);
        WRCheck([nextBefore isEqualToDate:atStart], @"08:00 的下一提醒应是 08:30");
        NSDate *nextAfterStart = WRNextCheckpointDate(atStart, settings, calendar);
        WRCheck([nextAfterStart isEqualToDate:firstCheck], @"08:30 后下一检查应是 09:30");
        NSDate *lunch = WRTestDate(calendar, 12, 30, 0);
        NSDate *morningLast = WRTestDate(calendar, 11, 30, 0);
        NSDate *afternoonFirst = WRTestDate(calendar, 14, 30, 0);
        WRCheck(WRExpectedAmountAtDate(lunch, settings, calendar) == 875,
                @"午休期间饮水进度应停在 875 ml");
        WRCheck([WRLatestCheckpoint(lunch, settings, calendar).date isEqualToDate:morningLast],
                @"午休期间最新检查点应停在 11:30");
        WRCheck([WRNextCheckpointDate(WRTestDate(calendar, 11, 31, 0), settings, calendar)
                 isEqualToDate:afternoonFirst],
                @"11:31 后下一检查应跳过午休到 14:30");
        NSDate *afterHourly = WRTestDate(calendar, 17, 31, 0);
        WRCheck([WRNextCheckpointDate(afterHourly, settings, calendar) isEqualToDate:finalCheck],
                @"17:31 的下一检查应是 18:00");
        NSDate *tomorrowStart = WRTestDate(calendar, 8, 30, 1);
        WRCheck([WRNextCheckpointDate(finalCheck, settings, calendar) isEqualToDate:tomorrowStart],
                @"18:00 后下一检查应是次日 08:30");

        WRCheck(WRTotalActiveMinutes(settings) == 480, @"两段工作时间合计应为 480 分钟");
        WRCheck(WRActiveMinutesElapsedAtDate(afternoonFirst, settings, calendar) == 270,
                @"14:30 应累计 270 个工作分钟");
        WRCheck(!WRIsDateInsideWorkSession(lunch, settings, calendar), @"午休不属于工作时段");
        WRCheck(WRIsDateInsideWorkSession(WRTestDate(calendar, 14, 0, 0), settings, calendar),
                @"14:00 应属于下午工作时段");

        NSDate *firstEye = WRTestDate(calendar, 8, 50, 0);
        NSDate *afternoonEye = WRTestDate(calendar, 13, 50, 0);
        WRCheck([WRNextEyeReminderDate(atStart, settings, calendar) isEqualToDate:firstEye],
                @"上午第一次护眼应为 08:50");
        WRCheck([WRLatestEyeReminderDate(firstEye, settings, calendar) isEqualToDate:firstEye],
                @"08:50 应识别为护眼提醒点");
        WRCheck([WRNextEyeReminderDate(WRTestDate(calendar, 11, 51, 0), settings, calendar)
                 isEqualToDate:afternoonEye],
                @"护眼提醒应跳过午休到 13:50");
        WRCheck([WRLatestMovementReminderDate(firstCheck, settings, calendar) isEqualToDate:firstCheck],
                @"09:30 应识别为起身提醒点");
        WRCheck([WRNextMovementReminderDate(WRTestDate(calendar, 11, 31, 0), settings, calendar)
                 isEqualToDate:afternoonFirst],
                @"起身提醒应跳过午休到 14:30");

        NSArray *entries = @[
            @{@"amountMl": @50},
            @{@"amountMl": @100},
            @{@"amountMl": @250},
            @{@"amountMl": @500},
            @{@"amountMl": @850},
            @{@"amountMl": @(-10)},
        ];
        WRCheck(WRTotalForEntries(entries) == 1750, @"水量合计应包含 50/100 ml 并忽略非正数");

        NSMutableDictionary *eightDays = [NSMutableDictionary dictionary];
        for (NSInteger offset = -7; offset <= 0; offset++) {
            NSString *key = WRDateKey(WRTestDate(calendar, 12, 0, offset), calendar);
            eightDays[key] = @[@{@"amountMl": @250}];
        }
        NSDictionary *pruned = WRPrunedRecords(eightDays, WRTestDate(calendar, 12, 0, 0), calendar);
        WRCheck(pruned.count == 7, @"历史记录只应保留最近七天");
        NSString *oldest = WRDateKey(WRTestDate(calendar, 12, 0, -7), calendar);
        WRCheck(pruned[oldest] == nil, @"第八天记录应被裁剪");
        NSMutableDictionary *eightWellnessDays = [NSMutableDictionary dictionary];
        for (NSInteger offset = -7; offset <= 0; offset++) {
            NSString *key = WRDateKey(WRTestDate(calendar, 12, 0, offset), calendar);
            eightWellnessDays[key] = @{@"eyeDue": @2, @"eyeCompleted": @1};
        }
        NSDictionary *prunedWellness = WRPrunedWellnessRecords(eightWellnessDays,
                                                                WRTestDate(calendar, 12, 0, 0), calendar);
        WRCheck(prunedWellness.count == 7, @"休息记录只应保留最近七天");
        WRCheck(prunedWellness[oldest] == nil, @"第八天休息记录应被裁剪");
        WRCheck(WRLastSevenDateKeys(WRTestDate(calendar, 12, 0, 0), calendar).count == 7,
                @"七日日期序列应始终包含七天");

        if (failures == 0) {
            printf("WRCoreTests passed: settings migration, split schedule, wellness cadence, pace, totals, validation, pruning\n");
            return 0;
        }
        fprintf(stderr, "%ld test(s) failed\n", (long)failures);
        return 1;
    }
}
