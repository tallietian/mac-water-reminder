#import "WRCore.h"
#import <math.h>

NSNotificationName const WRStoreDidChangeNotification = @"WRStoreDidChangeNotification";
NSNotificationName const WRSettingsDidChangeNotification = @"WRSettingsDidChangeNotification";

NSString * const WRRecordsDefaultsKey = @"records.v1";
NSString * const WRWellnessRecordsDefaultsKey = @"wellness.records.v1";
NSString * const WRLastCheckpointDefaultsKey = @"reminder.lastCheckpoint.v1";
NSString * const WRSnoozeUntilDefaultsKey = @"reminder.snoozeUntil.v1";
NSString * const WRSnoozeExpectedDefaultsKey = @"reminder.snoozeExpected.v1";
NSString * const WRLastEyeReminderDefaultsKey = @"reminder.lastEye.v1";
NSString * const WRLastMovementReminderDefaultsKey = @"reminder.lastMovement.v1";
NSString * const WRMovementSnoozeUntilDefaultsKey = @"reminder.movementSnoozeUntil.v1";

NSString * const WRWellnessTypeEye = @"eye";
NSString * const WRWellnessTypeMovement = @"movement";

static NSString * const WRDailyGoalKey = @"settings.dailyGoalMl";
static NSString * const WRCupCapacityKey = @"settings.cupCapacityMl";
static NSString * const WRMarkKey = @"settings.markMl";
static NSString * const WRActiveStartKey = @"settings.activeStartMinute";
static NSString * const WRLunchStartKey = @"settings.lunchStartMinute";
static NSString * const WRAfternoonStartKey = @"settings.afternoonStartMinute";
static NSString * const WRActiveEndKey = @"settings.activeEndMinute";
static NSString * const WRIntervalKey = @"settings.intervalMinutes";
static NSString * const WRSnoozeKey = @"settings.snoozeMinutes";
static NSString * const WREyeIntervalKey = @"settings.eyeIntervalMinutes";
static NSString * const WREyeBreakSecondsKey = @"settings.eyeBreakSeconds";
static NSString * const WRMovementIntervalKey = @"settings.movementIntervalMinutes";
static NSString * const WRMovementBreakKey = @"settings.movementBreakMinutes";
static NSString * const WRMovementSnoozeKey = @"settings.movementSnoozeMinutes";
static NSString * const WREyeEnabledKey = @"settings.eyeRemindersEnabled";
static NSString * const WRMovementEnabledKey = @"settings.movementRemindersEnabled";
static NSString * const WRSoundKey = @"settings.soundEnabled";
static NSString * const WRShowInDockKey = @"settings.showInDock";
static NSString * const WRLaunchAtLoginKey = @"settings.launchAtLogin";

static NSString * const WREyeDueMetric = @"eyeDue";
static NSString * const WREyeCompletedMetric = @"eyeCompleted";
static NSString * const WRMovementDueMetric = @"movementDue";
static NSString * const WRMovementCompletedMetric = @"movementCompleted";

@implementation WRSettings

+ (void)registerDefaultsInUserDefaults:(NSUserDefaults *)defaults {
    [defaults registerDefaults:@{
        WRDailyGoalKey: @2000,
        WRCupCapacityKey: @1000,
        WRMarkKey: @850,
        WRActiveStartKey: @(8 * 60 + 30),
        WRLunchStartKey: @(12 * 60),
        WRAfternoonStartKey: @(13 * 60 + 30),
        WRActiveEndKey: @(18 * 60),
        WRIntervalKey: @60,
        WRSnoozeKey: @15,
        WREyeIntervalKey: @20,
        WREyeBreakSecondsKey: @50,
        WRMovementIntervalKey: @60,
        WRMovementBreakKey: @5,
        WRMovementSnoozeKey: @10,
        WREyeEnabledKey: @YES,
        WRMovementEnabledKey: @YES,
        WRSoundKey: @YES,
        WRShowInDockKey: @YES,
        WRLaunchAtLoginKey: @NO,
    }];
}

+ (instancetype)loadFromUserDefaults:(NSUserDefaults *)defaults {
    [self registerDefaultsInUserDefaults:defaults];
    WRSettings *settings = [[self alloc] init];
    settings.dailyGoalMl = [defaults integerForKey:WRDailyGoalKey];
    settings.cupCapacityMl = [defaults integerForKey:WRCupCapacityKey];
    settings.markMl = [defaults integerForKey:WRMarkKey];
    settings.activeStartMinute = [defaults integerForKey:WRActiveStartKey];
    settings.lunchStartMinute = [defaults integerForKey:WRLunchStartKey];
    settings.afternoonStartMinute = [defaults integerForKey:WRAfternoonStartKey];
    settings.activeEndMinute = [defaults integerForKey:WRActiveEndKey];
    settings.intervalMinutes = [defaults integerForKey:WRIntervalKey];
    settings.snoozeMinutes = [defaults integerForKey:WRSnoozeKey];
    settings.eyeIntervalMinutes = [defaults integerForKey:WREyeIntervalKey];
    settings.eyeBreakSeconds = [defaults integerForKey:WREyeBreakSecondsKey];
    settings.movementIntervalMinutes = [defaults integerForKey:WRMovementIntervalKey];
    settings.movementBreakMinutes = [defaults integerForKey:WRMovementBreakKey];
    settings.movementSnoozeMinutes = [defaults integerForKey:WRMovementSnoozeKey];
    settings.eyeRemindersEnabled = [defaults boolForKey:WREyeEnabledKey];
    settings.movementRemindersEnabled = [defaults boolForKey:WRMovementEnabledKey];
    settings.soundEnabled = [defaults boolForKey:WRSoundKey];
    settings.showInDock = [defaults boolForKey:WRShowInDockKey];
    settings.launchAtLogin = [defaults boolForKey:WRLaunchAtLoginKey];
    return settings;
}

- (void)saveToUserDefaults:(NSUserDefaults *)defaults {
    [defaults setInteger:self.dailyGoalMl forKey:WRDailyGoalKey];
    [defaults setInteger:self.cupCapacityMl forKey:WRCupCapacityKey];
    [defaults setInteger:self.markMl forKey:WRMarkKey];
    [defaults setInteger:self.activeStartMinute forKey:WRActiveStartKey];
    [defaults setInteger:self.lunchStartMinute forKey:WRLunchStartKey];
    [defaults setInteger:self.afternoonStartMinute forKey:WRAfternoonStartKey];
    [defaults setInteger:self.activeEndMinute forKey:WRActiveEndKey];
    [defaults setInteger:self.intervalMinutes forKey:WRIntervalKey];
    [defaults setInteger:self.snoozeMinutes forKey:WRSnoozeKey];
    [defaults setInteger:self.eyeIntervalMinutes forKey:WREyeIntervalKey];
    [defaults setInteger:self.eyeBreakSeconds forKey:WREyeBreakSecondsKey];
    [defaults setInteger:self.movementIntervalMinutes forKey:WRMovementIntervalKey];
    [defaults setInteger:self.movementBreakMinutes forKey:WRMovementBreakKey];
    [defaults setInteger:self.movementSnoozeMinutes forKey:WRMovementSnoozeKey];
    [defaults setBool:self.eyeRemindersEnabled forKey:WREyeEnabledKey];
    [defaults setBool:self.movementRemindersEnabled forKey:WRMovementEnabledKey];
    [defaults setBool:self.soundEnabled forKey:WRSoundKey];
    [defaults setBool:self.showInDock forKey:WRShowInDockKey];
    [defaults setBool:self.launchAtLogin forKey:WRLaunchAtLoginKey];
}

- (BOOL)validateWithMessage:(NSString **)message {
    NSString *error = nil;
    if (self.dailyGoalMl < 250 || self.dailyGoalMl > 10000) {
        error = @"每日目标需在 250–10000 ml 之间。";
    } else if (self.cupCapacityMl < 100 || self.cupCapacityMl > 5000) {
        error = @"水杯容量需在 100–5000 ml 之间。";
    } else if (self.markMl < 50 || self.markMl >= self.cupCapacityMl) {
        error = @"刻度需大于 50 ml，并小于水杯容量。";
    } else if (self.activeStartMinute < 0 || self.activeEndMinute >= 24 * 60 ||
               self.activeStartMinute >= self.lunchStartMinute ||
               self.lunchStartMinute >= self.afternoonStartMinute ||
               self.afternoonStartMinute >= self.activeEndMinute ||
               self.lunchStartMinute - self.activeStartMinute < 30 ||
               self.activeEndMinute - self.afternoonStartMinute < 30) {
        error = @"工作时段需按“上午开始＜午休开始＜下午开始＜下班”设置。";
    } else if (self.intervalMinutes < 15 || self.intervalMinutes > 240) {
        error = @"检查间隔需在 15–240 分钟之间。";
    } else if (self.snoozeMinutes < 5 || self.snoozeMinutes > 120) {
        error = @"稍后提醒需在 5–120 分钟之间。";
    } else if (self.eyeIntervalMinutes < 10 || self.eyeIntervalMinutes > 60) {
        error = @"护眼间隔需在 10–60 分钟之间。";
    } else if (self.eyeBreakSeconds < 20 || self.eyeBreakSeconds > 180) {
        error = @"护眼时长需在 20–180 秒之间。";
    } else if (self.movementIntervalMinutes < 30 || self.movementIntervalMinutes > 180) {
        error = @"久坐间隔需在 30–180 分钟之间。";
    } else if (self.movementBreakMinutes < 1 || self.movementBreakMinutes > 30) {
        error = @"活动时长需在 1–30 分钟之间。";
    } else if (self.movementSnoozeMinutes < 5 || self.movementSnoozeMinutes > 60) {
        error = @"久坐稍后提醒需在 5–60 分钟之间。";
    }
    if (message != NULL) {
        *message = error;
    }
    return error == nil;
}

- (id)copyWithZone:(NSZone *)zone {
    WRSettings *copy = [[[self class] allocWithZone:zone] init];
    copy.dailyGoalMl = self.dailyGoalMl;
    copy.cupCapacityMl = self.cupCapacityMl;
    copy.markMl = self.markMl;
    copy.activeStartMinute = self.activeStartMinute;
    copy.lunchStartMinute = self.lunchStartMinute;
    copy.afternoonStartMinute = self.afternoonStartMinute;
    copy.activeEndMinute = self.activeEndMinute;
    copy.intervalMinutes = self.intervalMinutes;
    copy.snoozeMinutes = self.snoozeMinutes;
    copy.eyeIntervalMinutes = self.eyeIntervalMinutes;
    copy.eyeBreakSeconds = self.eyeBreakSeconds;
    copy.movementIntervalMinutes = self.movementIntervalMinutes;
    copy.movementBreakMinutes = self.movementBreakMinutes;
    copy.movementSnoozeMinutes = self.movementSnoozeMinutes;
    copy.eyeRemindersEnabled = self.eyeRemindersEnabled;
    copy.movementRemindersEnabled = self.movementRemindersEnabled;
    copy.soundEnabled = self.soundEnabled;
    copy.showInDock = self.showInDock;
    copy.launchAtLogin = self.launchAtLogin;
    return copy;
}

@end

@implementation WRCheckpoint
@end

NSString *WRDateKey(NSDate *date, NSCalendar *calendar) {
    NSDateComponents *components = [calendar components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay)
                                                fromDate:date];
    return [NSString stringWithFormat:@"%04ld-%02ld-%02ld", (long)components.year,
            (long)components.month, (long)components.day];
}

NSDate *WRDateAtMinuteOfDay(NSDate *day, NSInteger minuteOfDay, NSCalendar *calendar) {
    NSDate *start = [calendar startOfDayForDate:day];
    NSDateComponents *components = [[NSDateComponents alloc] init];
    components.minute = minuteOfDay;
    return [calendar dateByAddingComponents:components toDate:start options:0] ?: start;
}

NSArray<NSString *> *WRLastSevenDateKeys(NSDate *date, NSCalendar *calendar) {
    NSMutableArray<NSString *> *keys = [NSMutableArray arrayWithCapacity:7];
    NSDate *start = [calendar startOfDayForDate:date];
    for (NSInteger offset = 6; offset >= 0; offset--) {
        NSDate *day = [calendar dateByAddingUnit:NSCalendarUnitDay value:-offset toDate:start options:0];
        [keys addObject:WRDateKey(day, calendar)];
    }
    return keys;
}

NSInteger WRTotalForEntries(NSArray<NSDictionary *> *entries) {
    NSInteger total = 0;
    for (NSDictionary *entry in entries) {
        NSNumber *amount = entry[@"amountMl"];
        if ([amount isKindOfClass:NSNumber.class] && amount.integerValue > 0) {
            total += amount.integerValue;
        }
    }
    return total;
}

NSInteger WRTotalForDateKey(NSDictionary<NSString *,NSArray<NSDictionary *> *> *records, NSString *dateKey) {
    NSArray *entries = records[dateKey];
    return [entries isKindOfClass:NSArray.class] ? WRTotalForEntries(entries) : 0;
}

NSDictionary<NSString *,NSArray<NSDictionary *> *> *WRPrunedRecords(NSDictionary *records,
                                                                      NSDate *date,
                                                                      NSCalendar *calendar) {
    NSSet<NSString *> *retainedKeys = [NSSet setWithArray:WRLastSevenDateKeys(date, calendar)];
    NSMutableDictionary *result = [NSMutableDictionary dictionaryWithCapacity:7];
    if (![records isKindOfClass:NSDictionary.class]) {
        return result;
    }
    [records enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
        (void)stop;
        if ([key isKindOfClass:NSString.class] && [retainedKeys containsObject:key] &&
            [value isKindOfClass:NSArray.class]) {
            result[key] = value;
        }
    }];
    return result;
}

NSDictionary<NSString *,NSDictionary *> *WRPrunedWellnessRecords(NSDictionary *records,
                                                                  NSDate *date,
                                                                  NSCalendar *calendar) {
    NSSet<NSString *> *retainedKeys = [NSSet setWithArray:WRLastSevenDateKeys(date, calendar)];
    NSMutableDictionary *result = [NSMutableDictionary dictionaryWithCapacity:7];
    if (![records isKindOfClass:NSDictionary.class]) {
        return result;
    }
    [records enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
        (void)stop;
        if ([key isKindOfClass:NSString.class] && [retainedKeys containsObject:key] &&
            [value isKindOfClass:NSDictionary.class]) {
            result[key] = value;
        }
    }];
    return result;
}

static NSInteger WRMinutesBetween(NSDate *start, NSDate *end, NSCalendar *calendar) {
    NSDateComponents *components = [calendar components:NSCalendarUnitMinute fromDate:start toDate:end options:0];
    return components.minute;
}

static NSArray<NSArray<NSNumber *> *> *WRWorkSessionMinutes(WRSettings *settings) {
    return @[
        @[@(settings.activeStartMinute), @(settings.lunchStartMinute)],
        @[@(settings.afternoonStartMinute), @(settings.activeEndMinute)],
    ];
}

NSInteger WRTotalActiveMinutes(WRSettings *settings) {
    NSInteger morning = MAX(0, settings.lunchStartMinute - settings.activeStartMinute);
    NSInteger afternoon = MAX(0, settings.activeEndMinute - settings.afternoonStartMinute);
    return morning + afternoon;
}

static NSInteger WRMinutesElapsedInSession(NSDate *date, NSInteger startMinute, NSInteger endMinute,
                                            NSCalendar *calendar) {
    NSDate *start = WRDateAtMinuteOfDay(date, startMinute, calendar);
    NSDate *end = WRDateAtMinuteOfDay(date, endMinute, calendar);
    if ([date compare:start] != NSOrderedDescending) {
        return 0;
    }
    if ([date compare:end] != NSOrderedAscending) {
        return MAX(0, endMinute - startMinute);
    }
    return MAX(0, WRMinutesBetween(start, date, calendar));
}

NSInteger WRActiveMinutesElapsedAtDate(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    NSInteger elapsed = 0;
    for (NSArray<NSNumber *> *session in WRWorkSessionMinutes(settings)) {
        elapsed += WRMinutesElapsedInSession(date, session[0].integerValue, session[1].integerValue, calendar);
    }
    return MIN(MAX(0, elapsed), MAX(0, WRTotalActiveMinutes(settings)));
}

BOOL WRIsDateInsideWorkSession(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    for (NSArray<NSNumber *> *session in WRWorkSessionMinutes(settings)) {
        NSDate *start = WRDateAtMinuteOfDay(date, session[0].integerValue, calendar);
        NSDate *end = WRDateAtMinuteOfDay(date, session[1].integerValue, calendar);
        if ([date compare:start] != NSOrderedAscending && [date compare:end] == NSOrderedAscending) {
            return YES;
        }
    }
    return NO;
}

NSInteger WRExpectedAmountAtDate(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    NSInteger totalMinutes = MAX(1, WRTotalActiveMinutes(settings));
    NSInteger elapsedMinutes = WRActiveMinutesElapsedAtDate(date, settings, calendar);
    if (elapsedMinutes <= 0) {
        return 0;
    }
    if (elapsedMinutes >= totalMinutes) {
        return settings.dailyGoalMl;
    }
    double expected = ((double)settings.dailyGoalMl * (double)elapsedMinutes) / (double)totalMinutes;
    return (NSInteger)ceil(expected);
}

NSString *WRReminderIdentifier(NSString *prefix, NSDate *date, NSCalendar *calendar) {
    NSDateComponents *components = [calendar components:(NSCalendarUnitHour | NSCalendarUnitMinute) fromDate:date];
    return [NSString stringWithFormat:@"%@-%@-%02ld:%02ld", prefix, WRDateKey(date, calendar),
            (long)components.hour, (long)components.minute];
}

static WRCheckpoint *WRMakeCheckpoint(NSDate *date, WRCheckpointKind kind,
                                      WRSettings *settings, NSCalendar *calendar) {
    WRCheckpoint *checkpoint = [[WRCheckpoint alloc] init];
    checkpoint.date = date;
    checkpoint.kind = kind;
    checkpoint.expectedMl = kind == WRCheckpointKindStart ? 0 : WRExpectedAmountAtDate(date, settings, calendar);
    checkpoint.identifier = WRReminderIdentifier(@"water", date, calendar);
    return checkpoint;
}

static NSArray<WRCheckpoint *> *WRWaterCheckpointsForDate(NSDate *date, WRSettings *settings,
                                                          NSCalendar *calendar) {
    NSMutableArray<WRCheckpoint *> *checkpoints = [NSMutableArray array];
    NSDate *start = WRDateAtMinuteOfDay(date, settings.activeStartMinute, calendar);
    [checkpoints addObject:WRMakeCheckpoint(start, WRCheckpointKindStart, settings, calendar)];
    NSInteger interval = MAX(1, settings.intervalMinutes);
    for (NSArray<NSNumber *> *session in WRWorkSessionMinutes(settings)) {
        NSInteger sessionStart = session[0].integerValue;
        NSInteger sessionEnd = session[1].integerValue;
        for (NSInteger minute = sessionStart + interval; minute < sessionEnd; minute += interval) {
            NSDate *checkpointDate = WRDateAtMinuteOfDay(date, minute, calendar);
            [checkpoints addObject:WRMakeCheckpoint(checkpointDate, WRCheckpointKindProgress, settings, calendar)];
        }
    }
    NSDate *end = WRDateAtMinuteOfDay(date, settings.activeEndMinute, calendar);
    [checkpoints addObject:WRMakeCheckpoint(end, WRCheckpointKindFinal, settings, calendar)];
    return checkpoints;
}

WRCheckpoint *WRLatestCheckpoint(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    WRCheckpoint *latest = nil;
    for (WRCheckpoint *candidate in WRWaterCheckpointsForDate(date, settings, calendar)) {
        if ([candidate.date compare:date] == NSOrderedDescending) {
            break;
        }
        latest = candidate;
    }
    return latest;
}

NSDate *WRNextCheckpointDate(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    for (WRCheckpoint *candidate in WRWaterCheckpointsForDate(date, settings, calendar)) {
        if ([candidate.date compare:date] == NSOrderedDescending) {
            return candidate.date;
        }
    }
    NSDate *tomorrow = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:date options:0] ?: date;
    return WRDateAtMinuteOfDay(tomorrow, settings.activeStartMinute, calendar);
}

static NSDate *WRLatestRecurringReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar,
                                              NSInteger intervalMinutes) {
    NSDate *latest = nil;
    NSInteger interval = MAX(1, intervalMinutes);
    for (NSArray<NSNumber *> *session in WRWorkSessionMinutes(settings)) {
        NSInteger sessionStart = session[0].integerValue;
        NSInteger sessionEnd = session[1].integerValue;
        for (NSInteger minute = sessionStart + interval; minute < sessionEnd; minute += interval) {
            NSDate *candidate = WRDateAtMinuteOfDay(date, minute, calendar);
            if ([candidate compare:date] == NSOrderedDescending) {
                return latest;
            }
            latest = candidate;
        }
    }
    return latest;
}

static NSDate *WRNextRecurringReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar,
                                            NSInteger intervalMinutes) {
    NSInteger interval = MAX(1, intervalMinutes);
    for (NSArray<NSNumber *> *session in WRWorkSessionMinutes(settings)) {
        NSInteger sessionStart = session[0].integerValue;
        NSInteger sessionEnd = session[1].integerValue;
        for (NSInteger minute = sessionStart + interval; minute < sessionEnd; minute += interval) {
            NSDate *candidate = WRDateAtMinuteOfDay(date, minute, calendar);
            if ([candidate compare:date] == NSOrderedDescending) {
                return candidate;
            }
        }
    }
    NSDate *tomorrow = [calendar dateByAddingUnit:NSCalendarUnitDay value:1 toDate:date options:0] ?: date;
    return WRDateAtMinuteOfDay(tomorrow, settings.activeStartMinute + interval, calendar);
}

NSDate *WRLatestEyeReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    return WRLatestRecurringReminderDate(date, settings, calendar, settings.eyeIntervalMinutes);
}

NSDate *WRNextEyeReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    return WRNextRecurringReminderDate(date, settings, calendar, settings.eyeIntervalMinutes);
}

NSDate *WRLatestMovementReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    return WRLatestRecurringReminderDate(date, settings, calendar, settings.movementIntervalMinutes);
}

NSDate *WRNextMovementReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar) {
    return WRNextRecurringReminderDate(date, settings, calendar, settings.movementIntervalMinutes);
}

@interface WRStore ()
@property (nonatomic, strong, readwrite) NSUserDefaults *defaults;
@property (nonatomic, strong, readwrite) NSCalendar *calendar;
@property (nonatomic, copy) NSString *currentDateKey;
@end

@implementation WRStore

- (instancetype)initWithUserDefaults:(NSUserDefaults *)defaults {
    self = [super init];
    if (self) {
        _defaults = defaults;
        _calendar = [NSCalendar currentCalendar];
        _settings = [WRSettings loadFromUserDefaults:defaults];
        _currentDateKey = WRDateKey([NSDate date], _calendar);
        [self pruneOldRecords];
    }
    return self;
}

- (NSDictionary<NSString *, NSArray<NSDictionary *> *> *)records {
    NSDictionary *records = [self.defaults dictionaryForKey:WRRecordsDefaultsKey];
    return [records isKindOfClass:NSDictionary.class] ? records : @{};
}

- (NSDictionary<NSString *, NSDictionary *> *)wellnessRecords {
    NSDictionary *records = [self.defaults dictionaryForKey:WRWellnessRecordsDefaultsKey];
    return [records isKindOfClass:NSDictionary.class] ? records : @{};
}

- (NSInteger)todayTotal {
    [self refreshForNewDayIfNeeded];
    return WRTotalForDateKey([self records], self.currentDateKey);
}

- (NSArray<NSDictionary *> *)todayEntries {
    [self refreshForNewDayIfNeeded];
    NSArray *entries = [self records][self.currentDateKey];
    return [entries isKindOfClass:NSArray.class] ? entries : @[];
}

- (void)addAmount:(NSInteger)amountMl {
    if (amountMl <= 0) {
        return;
    }
    [self refreshForNewDayIfNeeded];
    NSMutableDictionary *records = [[self records] mutableCopy];
    NSMutableArray *entries = [records[self.currentDateKey] mutableCopy] ?: [NSMutableArray array];
    [entries addObject:@{
        @"timestamp": [NSDate date],
        @"amountMl": @(amountMl),
    }];
    records[self.currentDateKey] = entries;
    [self.defaults setObject:records forKey:WRRecordsDefaultsKey];
    [self pruneOldRecords];
    [NSNotificationCenter.defaultCenter postNotificationName:WRStoreDidChangeNotification object:self];
}

- (BOOL)undoLastEntry {
    [self refreshForNewDayIfNeeded];
    NSMutableDictionary *records = [[self records] mutableCopy];
    NSMutableArray *entries = [records[self.currentDateKey] mutableCopy];
    if (entries.count == 0) {
        return NO;
    }
    [entries removeLastObject];
    if (entries.count == 0) {
        [records removeObjectForKey:self.currentDateKey];
    } else {
        records[self.currentDateKey] = entries;
    }
    [self.defaults setObject:records forKey:WRRecordsDefaultsKey];
    [NSNotificationCenter.defaultCenter postNotificationName:WRStoreDidChangeNotification object:self];
    return YES;
}

- (NSDictionary<NSString *, NSNumber *> *)todayWellnessSummary {
    [self refreshForNewDayIfNeeded];
    NSDictionary *summary = [self wellnessRecords][self.currentDateKey];
    return @{
        WREyeDueMetric: @([summary[WREyeDueMetric] integerValue]),
        WREyeCompletedMetric: @([summary[WREyeCompletedMetric] integerValue]),
        WRMovementDueMetric: @([summary[WRMovementDueMetric] integerValue]),
        WRMovementCompletedMetric: @([summary[WRMovementCompletedMetric] integerValue]),
    };
}

- (void)incrementWellnessMetric:(NSString *)metric {
    [self refreshForNewDayIfNeeded];
    NSMutableDictionary *records = [[self wellnessRecords] mutableCopy];
    NSMutableDictionary *summary = [records[self.currentDateKey] mutableCopy] ?: [NSMutableDictionary dictionary];
    summary[metric] = @([summary[metric] integerValue] + 1);
    records[self.currentDateKey] = summary;
    [self.defaults setObject:records forKey:WRWellnessRecordsDefaultsKey];
    [self pruneOldRecords];
    [NSNotificationCenter.defaultCenter postNotificationName:WRStoreDidChangeNotification object:self];
}

- (void)recordWellnessDueForType:(NSString *)type {
    if ([type isEqualToString:WRWellnessTypeEye]) {
        [self incrementWellnessMetric:WREyeDueMetric];
    } else if ([type isEqualToString:WRWellnessTypeMovement]) {
        [self incrementWellnessMetric:WRMovementDueMetric];
    }
}

- (void)recordWellnessCompletionForType:(NSString *)type {
    if ([type isEqualToString:WRWellnessTypeEye]) {
        [self incrementWellnessMetric:WREyeCompletedMetric];
    } else if ([type isEqualToString:WRWellnessTypeMovement]) {
        [self incrementWellnessMetric:WRMovementCompletedMetric];
    }
}

- (NSArray<NSDictionary *> *)lastSevenDayTotals {
    [self refreshForNewDayIfNeeded];
    NSDictionary *records = [self records];
    NSDictionary *wellnessRecords = [self wellnessRecords];
    NSArray<NSString *> *keys = WRLastSevenDateKeys([NSDate date], self.calendar);
    NSMutableArray *result = [NSMutableArray arrayWithCapacity:7];
    for (NSString *key in keys) {
        NSArray *parts = [key componentsSeparatedByString:@"-"];
        NSDateComponents *components = [[NSDateComponents alloc] init];
        if (parts.count == 3) {
            components.year = [parts[0] integerValue];
            components.month = [parts[1] integerValue];
            components.day = [parts[2] integerValue];
        }
        NSDate *date = [self.calendar dateFromComponents:components] ?: [NSDate date];
        NSDictionary *wellness = wellnessRecords[key];
        [result addObject:@{
            @"dateKey": key,
            @"date": date,
            @"totalMl": @(WRTotalForDateKey(records, key)),
            WREyeDueMetric: @([wellness[WREyeDueMetric] integerValue]),
            WREyeCompletedMetric: @([wellness[WREyeCompletedMetric] integerValue]),
            WRMovementDueMetric: @([wellness[WRMovementDueMetric] integerValue]),
            WRMovementCompletedMetric: @([wellness[WRMovementCompletedMetric] integerValue]),
        }];
    }
    return result;
}

- (void)saveSettings:(WRSettings *)settings {
    NSString *message = nil;
    if (![settings validateWithMessage:&message]) {
        return;
    }
    self.settings = [settings copy];
    [self.settings saveToUserDefaults:self.defaults];
    [NSNotificationCenter.defaultCenter postNotificationName:WRSettingsDidChangeNotification object:self];
    [NSNotificationCenter.defaultCenter postNotificationName:WRStoreDidChangeNotification object:self];
}

- (void)refreshForNewDayIfNeeded {
    NSString *todayKey = WRDateKey([NSDate date], self.calendar);
    if (![todayKey isEqualToString:self.currentDateKey]) {
        self.currentDateKey = todayKey;
        [self pruneOldRecords];
        [NSNotificationCenter.defaultCenter postNotificationName:WRStoreDidChangeNotification object:self];
    }
}

- (void)pruneOldRecords {
    NSDictionary *records = [self records];
    NSDictionary *pruned = WRPrunedRecords(records, [NSDate date], self.calendar);
    if (![pruned isEqualToDictionary:records]) {
        [self.defaults setObject:pruned forKey:WRRecordsDefaultsKey];
    }
    NSDictionary *wellnessRecords = [self wellnessRecords];
    NSDictionary *prunedWellness = WRPrunedWellnessRecords(wellnessRecords, [NSDate date], self.calendar);
    if (![prunedWellness isEqualToDictionary:wellnessRecords]) {
        [self.defaults setObject:prunedWellness forKey:WRWellnessRecordsDefaultsKey];
    }
}

@end
