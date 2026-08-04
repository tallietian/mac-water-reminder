#import "WRReminderScheduler.h"
#import "WRCore.h"
#import <Cocoa/Cocoa.h>
#import <CoreGraphics/CoreGraphics.h>

NSNotificationName const WRNotificationStatusDidChangeNotification = @"WRNotificationStatusDidChangeNotification";
NSNotificationName const WROpenPopoverNotification = @"WROpenPopoverNotification";
NSNotificationName const WRShowEyeRestNotification = @"WRShowEyeRestNotification";
NSNotificationName const WRShowMovementPromptNotification = @"WRShowMovementPromptNotification";
NSNotificationName const WRShowMovementBreakNotification = @"WRShowMovementBreakNotification";
NSNotificationName const WRDismissMovementPromptNotification = @"WRDismissMovementPromptNotification";

static NSString * const WRWaterCategoryIdentifier = @"WATER_REMINDER";
static NSString * const WRWaterSnoozeActionIdentifier = @"WATER_SNOOZE";
static NSString * const WRWaterOpenActionIdentifier = @"WATER_OPEN";
static NSString * const WRMovementCategoryIdentifier = @"MOVEMENT_REMINDER";
static NSString * const WRMovementStartActionIdentifier = @"MOVEMENT_START";
static NSString * const WRMovementSnoozeActionIdentifier = @"MOVEMENT_SNOOZE";
static NSString * const WRMovementSkipActionIdentifier = @"MOVEMENT_SKIP";

static NSTimeInterval WRSystemIdleSeconds(void) {
    return CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateCombinedSessionState,
                                                  kCGAnyInputEventType);
}

static BOOL WRDatesShareMinute(NSDate *first, NSDate *second, NSCalendar *calendar) {
    if (!first || !second) {
        return NO;
    }
    NSDateComponents *left = [calendar components:(NSCalendarUnitYear | NSCalendarUnitMonth |
                                                   NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute)
                                          fromDate:first];
    NSDateComponents *right = [calendar components:(NSCalendarUnitYear | NSCalendarUnitMonth |
                                                    NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute)
                                           fromDate:second];
    return left.year == right.year && left.month == right.month && left.day == right.day &&
        left.hour == right.hour && left.minute == right.minute;
}

@interface WRReminderScheduler ()
@property (nonatomic, strong) WRStore *store;
@property (nonatomic, strong) UNUserNotificationCenter *notificationCenter;
@property (nonatomic, strong, nullable) NSTimer *timer;
@property (nonatomic, readwrite) UNAuthorizationStatus authorizationStatus;
@property (nonatomic) BOOL started;
@end

@implementation WRReminderScheduler

- (instancetype)initWithStore:(WRStore *)store {
    self = [super init];
    if (self) {
        _store = store;
        _notificationCenter = [UNUserNotificationCenter currentNotificationCenter];
        _authorizationStatus = UNAuthorizationStatusNotDetermined;
    }
    return self;
}

- (void)dealloc {
    [self.timer invalidate];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}

- (void)start {
    if (self.started) {
        return;
    }
    self.started = YES;
    self.notificationCenter.delegate = self;
    [self registerNotificationActions];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(storeDidChange:)
                                               name:WRStoreDidChangeNotification object:self.store];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(settingsDidChange:)
                                               name:WRSettingsDidChangeNotification object:self.store];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(clockOrDayChanged:)
                                               name:NSCalendarDayChangedNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(clockOrDayChanged:)
                                               name:NSSystemClockDidChangeNotification object:nil];
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(workspaceDidWake:)
                                                            name:NSWorkspaceDidWakeNotification object:nil];
    [self refreshAuthorizationStatus];
    [self requestAuthorizationIfNeeded];
    [self scheduleNextTimer];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self handleDueEventsAtDate:[NSDate date]];
    });
}

- (void)registerNotificationActions {
    NSString *waterSnoozeTitle = [NSString stringWithFormat:@"稍后 %ld 分钟",
                                  (long)self.store.settings.snoozeMinutes];
    UNNotificationAction *waterSnooze = [UNNotificationAction actionWithIdentifier:WRWaterSnoozeActionIdentifier
                                                                              title:waterSnoozeTitle
                                                                            options:UNNotificationActionOptionNone];
    UNNotificationAction *waterOpen = [UNNotificationAction actionWithIdentifier:WRWaterOpenActionIdentifier
                                                                            title:@"打开记录"
                                                                          options:UNNotificationActionOptionForeground];
    UNNotificationCategory *waterCategory = [UNNotificationCategory categoryWithIdentifier:WRWaterCategoryIdentifier
                                                                                      actions:@[waterSnooze, waterOpen]
                                                                            intentIdentifiers:@[]
                                                                                      options:UNNotificationCategoryOptionCustomDismissAction];

    NSString *movementStartTitle = [NSString stringWithFormat:@"开始 %ld 分钟",
                                    (long)self.store.settings.movementBreakMinutes];
    UNNotificationAction *movementStart = [UNNotificationAction actionWithIdentifier:WRMovementStartActionIdentifier
                                                                                 title:movementStartTitle
                                                                               options:UNNotificationActionOptionForeground];
    NSString *movementSnoozeTitle = [NSString stringWithFormat:@"稍后 %ld 分钟",
                                     (long)self.store.settings.movementSnoozeMinutes];
    UNNotificationAction *movementSnooze = [UNNotificationAction actionWithIdentifier:WRMovementSnoozeActionIdentifier
                                                                                  title:movementSnoozeTitle
                                                                                options:UNNotificationActionOptionNone];
    UNNotificationAction *movementSkip = [UNNotificationAction actionWithIdentifier:WRMovementSkipActionIdentifier
                                                                                title:@"跳过本次"
                                                                              options:UNNotificationActionOptionNone];
    UNNotificationCategory *movementCategory = [UNNotificationCategory categoryWithIdentifier:WRMovementCategoryIdentifier
                                                                                         actions:@[movementStart, movementSnooze, movementSkip]
                                                                               intentIdentifiers:@[]
                                                                                         options:UNNotificationCategoryOptionCustomDismissAction];
    [self.notificationCenter setNotificationCategories:[NSSet setWithObjects:waterCategory, movementCategory, nil]];
}

- (void)requestAuthorizationIfNeeded {
    [self.notificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        if (settings.authorizationStatus != UNAuthorizationStatusNotDetermined) {
            return;
        }
        UNAuthorizationOptions options = UNAuthorizationOptionAlert | UNAuthorizationOptionSound;
        [self.notificationCenter requestAuthorizationWithOptions:options
                                               completionHandler:^(BOOL granted, NSError *error) {
            (void)granted;
            (void)error;
            dispatch_async(dispatch_get_main_queue(), ^{
                [self refreshAuthorizationStatus];
            });
        }];
    }];
}

- (void)refreshAuthorizationStatus {
    [self.notificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        dispatch_async(dispatch_get_main_queue(), ^{
            BOOL changed = self.authorizationStatus != settings.authorizationStatus;
            self.authorizationStatus = settings.authorizationStatus;
            if (changed || self.started) {
                [NSNotificationCenter.defaultCenter postNotificationName:WRNotificationStatusDidChangeNotification object:self];
            }
        });
    }];
}

- (void)storeDidChange:(NSNotification *)notification {
    NSInteger total = self.store.todayTotal;
    NSInteger expected = [self.store.defaults integerForKey:WRSnoozeExpectedDefaultsKey];
    if (total >= self.store.settings.dailyGoalMl || (expected > 0 && total >= expected)) {
        [self clearSnooze];
    }
    [self scheduleNextTimer];
}

- (void)settingsDidChange:(NSNotification *)notification {
    [self registerNotificationActions];
    [self clearSnooze];
    [self.store.defaults removeObjectForKey:WRMovementSnoozeUntilDefaultsKey];
    [self scheduleNextTimer];
}

- (void)clockOrDayChanged:(NSNotification *)notification {
    [self.store refreshForNewDayIfNeeded];
    [self handleDueEventsAtDate:[NSDate date]];
}

- (void)workspaceDidWake:(NSNotification *)notification {
    [self.store refreshForNewDayIfNeeded];
    [self handleDueEventsAtDate:[NSDate date]];
}

- (void)scheduleNextTimer {
    [self.timer invalidate];
    self.timer = nil;
    NSDate *now = [NSDate date];
    WRSettings *settings = self.store.settings;
    NSMutableArray<NSDate *> *candidates = [NSMutableArray arrayWithObject:
        WRNextCheckpointDate(now, settings, self.store.calendar)];
    if (settings.eyeRemindersEnabled) {
        [candidates addObject:WRNextEyeReminderDate(now, settings, self.store.calendar)];
    }
    if (settings.movementRemindersEnabled) {
        [candidates addObject:WRNextMovementReminderDate(now, settings, self.store.calendar)];
    }
    for (NSString *key in @[WRSnoozeUntilDefaultsKey, WRMovementSnoozeUntilDefaultsKey]) {
        NSDate *snooze = [self.store.defaults objectForKey:key];
        if ([snooze isKindOfClass:NSDate.class] && [snooze compare:now] == NSOrderedDescending) {
            [candidates addObject:snooze];
        }
    }
    NSDate *next = candidates.firstObject;
    for (NSDate *candidate in candidates) {
        if ([candidate compare:next] == NSOrderedAscending) {
            next = candidate;
        }
    }
    NSTimeInterval interval = MAX(1.0, [next timeIntervalSinceDate:now]);
    __weak typeof(self) weakSelf = self;
    NSTimer *timer = [NSTimer timerWithTimeInterval:interval repeats:NO block:^(NSTimer *timer) {
        (void)timer;
        [weakSelf handleDueEventsAtDate:[NSDate date]];
    }];
    timer.tolerance = MIN(5.0, MAX(0.5, interval * 0.02));
    self.timer = timer;
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

- (void)handleDueEventsAtDate:(NSDate *)date {
    [self.store refreshForNewDayIfNeeded];
    NSDate *movementDate = nil;
    BOOL movementSent = [self evaluateLatestMovementAtDate:date deliveredDate:&movementDate];
    [self evaluateLatestWaterCheckpointAtDate:date
                         suppressProgressDate:movementSent ? movementDate : nil];
    [self evaluateLatestEyeReminderAtDate:date suppressDate:movementSent ? movementDate : nil];

    NSDate *snooze = [self.store.defaults objectForKey:WRSnoozeUntilDefaultsKey];
    if ([snooze isKindOfClass:NSDate.class] && [snooze compare:date] != NSOrderedDescending) {
        NSInteger expected = [self.store.defaults integerForKey:WRSnoozeExpectedDefaultsKey];
        NSInteger currentExpected = WRExpectedAmountAtDate(date, self.store.settings, self.store.calendar);
        expected = MAX(expected, currentExpected);
        NSInteger total = self.store.todayTotal;
        if (total < expected && total < self.store.settings.dailyGoalMl) {
            NSInteger shortfall = MIN(self.store.settings.dailyGoalMl - total, MAX(0, expected - total));
            [self sendWaterNotificationWithTitle:@"稍后提醒：该补水了"
                                            body:[NSString stringWithFormat:@"今天已记录 %ld ml，按当前进度还差 %ld ml。",
                                                  (long)total, (long)shortfall]
                                      expectedMl:expected];
        }
        [self clearSnooze];
    }

    NSDate *movementSnooze = [self.store.defaults objectForKey:WRMovementSnoozeUntilDefaultsKey];
    if ([movementSnooze isKindOfClass:NSDate.class] &&
        [movementSnooze compare:date] != NSOrderedDescending) {
        if (self.store.settings.movementRemindersEnabled && WRSystemIdleSeconds() < 180.0) {
            NSInteger total = self.store.todayTotal;
            NSInteger expected = WRExpectedAmountAtDate(date, self.store.settings, self.store.calendar);
            NSInteger shortfall = total < expected ? expected - total : 0;
            [self sendMovementNotificationWithWaterShortfall:shortfall recordDue:NO];
        }
        [self.store.defaults removeObjectForKey:WRMovementSnoozeUntilDefaultsKey];
    }
    [self scheduleNextTimer];
}

- (BOOL)evaluateLatestMovementAtDate:(NSDate *)date deliveredDate:(NSDate **)deliveredDate {
    if (!self.store.settings.movementRemindersEnabled) {
        return NO;
    }
    NSDate *reminderDate = WRLatestMovementReminderDate(date, self.store.settings, self.store.calendar);
    if (!reminderDate) {
        return NO;
    }
    NSString *identifier = WRReminderIdentifier(@"movement", reminderDate, self.store.calendar);
    NSString *lastIdentifier = [self.store.defaults stringForKey:WRLastMovementReminderDefaultsKey];
    if ([identifier isEqualToString:lastIdentifier]) {
        return NO;
    }
    [self.store.defaults setObject:identifier forKey:WRLastMovementReminderDefaultsKey];
    NSTimeInterval lateness = [date timeIntervalSinceDate:reminderDate];
    if (lateness > 5.0 * 60.0 || WRSystemIdleSeconds() >= 180.0) {
        return NO;
    }
    NSInteger total = self.store.todayTotal;
    NSInteger expected = WRExpectedAmountAtDate(reminderDate, self.store.settings, self.store.calendar);
    NSInteger shortfall = total < expected ? expected - total : 0;
    BOOL sent = [self sendMovementNotificationWithWaterShortfall:shortfall recordDue:YES];
    if (sent && deliveredDate != NULL) {
        *deliveredDate = reminderDate;
    }
    return sent;
}

- (void)evaluateLatestEyeReminderAtDate:(NSDate *)date suppressDate:(NSDate *)suppressDate {
    if (!self.store.settings.eyeRemindersEnabled) {
        return;
    }
    NSDate *reminderDate = WRLatestEyeReminderDate(date, self.store.settings, self.store.calendar);
    if (!reminderDate) {
        return;
    }
    NSString *identifier = WRReminderIdentifier(@"eye", reminderDate, self.store.calendar);
    NSString *lastIdentifier = [self.store.defaults stringForKey:WRLastEyeReminderDefaultsKey];
    if ([identifier isEqualToString:lastIdentifier]) {
        return;
    }
    [self.store.defaults setObject:identifier forKey:WRLastEyeReminderDefaultsKey];
    if (WRDatesShareMinute(reminderDate, suppressDate, self.store.calendar)) {
        return;
    }
    NSTimeInterval lateness = [date timeIntervalSinceDate:reminderDate];
    if (lateness > 2.0 * 60.0 || WRSystemIdleSeconds() >= 60.0) {
        return;
    }
    [self.store recordWellnessDueForType:WRWellnessTypeEye];
    [NSNotificationCenter.defaultCenter postNotificationName:WRShowEyeRestNotification
                                                       object:self
                                                     userInfo:@{@"duration": @(self.store.settings.eyeBreakSeconds)}];
}

- (BOOL)evaluateLatestWaterCheckpointAtDate:(NSDate *)date suppressProgressDate:(NSDate *)suppressDate {
    WRCheckpoint *checkpoint = WRLatestCheckpoint(date, self.store.settings, self.store.calendar);
    if (!checkpoint) {
        return NO;
    }
    NSString *lastIdentifier = [self.store.defaults stringForKey:WRLastCheckpointDefaultsKey];
    if ([lastIdentifier isEqualToString:checkpoint.identifier]) {
        return NO;
    }
    [self.store.defaults setObject:checkpoint.identifier forKey:WRLastCheckpointDefaultsKey];
    if (checkpoint.kind == WRCheckpointKindProgress &&
        WRDatesShareMinute(checkpoint.date, suppressDate, self.store.calendar)) {
        return NO;
    }
    NSInteger total = self.store.todayTotal;
    if (total >= self.store.settings.dailyGoalMl) {
        [self clearSnooze];
        return NO;
    }

    if (checkpoint.kind == WRCheckpointKindStart) {
        if (total > 0) {
            return NO;
        }
        [self sendWaterNotificationWithTitle:@"上班时间，先喝一杯水"
                                        body:[NSString stringWithFormat:@"今天目标 %ld ml，先喝 250 ml 开个好头。",
                                              (long)self.store.settings.dailyGoalMl]
                                  expectedMl:250];
        return YES;
    }

    if (checkpoint.kind == WRCheckpointKindFinal) {
        NSInteger remaining = MAX(0, self.store.settings.dailyGoalMl - total);
        if (remaining == 0) {
            return NO;
        }
        [self sendWaterNotificationWithTitle:[NSString stringWithFormat:@"今天还差 %ld ml", (long)remaining]
                                        body:[NSString stringWithFormat:@"下班前目标 %ld ml，当前已记录 %ld ml。",
                                              (long)self.store.settings.dailyGoalMl, (long)total]
                                  expectedMl:self.store.settings.dailyGoalMl];
        return YES;
    }

    if (total < checkpoint.expectedMl) {
        NSInteger shortfall = checkpoint.expectedMl - total;
        [self sendWaterNotificationWithTitle:@"该补水了"
                                        body:[NSString stringWithFormat:@"按进度应喝 %ld ml，已记录 %ld ml，还差 %ld ml。",
                                              (long)checkpoint.expectedMl, (long)total, (long)shortfall]
                                  expectedMl:checkpoint.expectedMl];
        return YES;
    }
    return NO;
}

- (BOOL)notificationsAreAvailable {
    return self.authorizationStatus == UNAuthorizationStatusAuthorized ||
        self.authorizationStatus == UNAuthorizationStatusProvisional;
}

- (BOOL)sendWaterNotificationWithTitle:(NSString *)title body:(NSString *)body expectedMl:(NSInteger)expectedMl {
    if (![self notificationsAreAvailable]) {
        return NO;
    }
    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
    content.title = title;
    content.body = body;
    content.categoryIdentifier = WRWaterCategoryIdentifier;
    content.userInfo = @{@"expectedMl": @(expectedMl), @"reminderType": @"water"};
    if (self.store.settings.soundEnabled) {
        content.sound = [UNNotificationSound defaultSound];
    }
    UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:1.0 repeats:NO];
    NSString *identifier = [NSString stringWithFormat:@"water-%@", NSUUID.UUID.UUIDString];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:identifier content:content trigger:trigger];
    [self.notificationCenter addNotificationRequest:request withCompletionHandler:nil];
    return YES;
}

- (BOOL)sendMovementNotificationWithWaterShortfall:(NSInteger)shortfall recordDue:(BOOL)recordDue {
    NSInteger breakMinutes = self.store.settings.movementBreakMinutes;
    if (recordDue) {
        [self.store recordWellnessDueForType:WRWellnessTypeMovement];
    }
    NSDictionary *userInfo = @{
        @"duration": @(breakMinutes * 60),
        @"snoozeMinutes": @(self.store.settings.movementSnoozeMinutes),
        @"waterShortfall": @(MAX(0, shortfall)),
    };
    [NSNotificationCenter.defaultCenter postNotificationName:WRShowMovementPromptNotification
                                                       object:self
                                                     userInfo:userInfo];

    if (![self notificationsAreAvailable]) {
        return YES;
    }
    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
    content.title = [NSString stringWithFormat:@"现在站起来 · 活动 %ld 分钟", (long)breakMinutes];
    NSString *movementText = @"先离开椅子走动，再放松肩颈和腰部。";
    content.body = shortfall > 0 ?
        [NSString stringWithFormat:@"%@ 饮水进度还差 %ld ml。", movementText, (long)shortfall] : movementText;
    content.categoryIdentifier = WRMovementCategoryIdentifier;
    content.userInfo = @{
        @"reminderType": @"movement",
        @"waterShortfall": @(MAX(0, shortfall)),
        @"duration": @(breakMinutes * 60),
    };
    UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:1.0 repeats:NO];
    NSString *identifier = [NSString stringWithFormat:@"movement-%@", NSUUID.UUID.UUIDString];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:identifier content:content trigger:trigger];
    [self.notificationCenter addNotificationRequest:request withCompletionHandler:nil];
    return YES;
}

- (void)clearSnooze {
    [self.store.defaults removeObjectForKey:WRSnoozeUntilDefaultsKey];
    [self.store.defaults removeObjectForKey:WRSnoozeExpectedDefaultsKey];
}

- (void)snoozeMovementFromNow {
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:
        self.store.settings.movementSnoozeMinutes * 60.0];
    [self.store.defaults setObject:until forKey:WRMovementSnoozeUntilDefaultsKey];
    [self scheduleNextTimer];
}

- (NSString *)nextReminderDescription {
    NSDate *now = [NSDate date];
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"zh_CN"];
    formatter.dateFormat = @"HH:mm";
    NSString *(^timeText)(NSDate *) = ^NSString *(NSDate *date) {
        NSString *time = [formatter stringFromDate:date];
        return [self.store.calendar isDate:date inSameDayAsDate:now] ? time :
            [NSString stringWithFormat:@"明天 %@", time];
    };

    NSMutableArray<NSString *> *parts = [NSMutableArray arrayWithCapacity:2];
    if (self.store.settings.eyeRemindersEnabled) {
        NSDate *eye = WRNextEyeReminderDate(now, self.store.settings, self.store.calendar);
        [parts addObject:[NSString stringWithFormat:@"护眼 %@", timeText(eye)]];
    }
    if (self.store.settings.movementRemindersEnabled) {
        NSDate *movement = WRNextMovementReminderDate(now, self.store.settings, self.store.calendar);
        NSDate *movementSnooze = [self.store.defaults objectForKey:WRMovementSnoozeUntilDefaultsKey];
        if ([movementSnooze isKindOfClass:NSDate.class] && [movementSnooze compare:now] == NSOrderedDescending &&
            [movementSnooze compare:movement] == NSOrderedAscending) {
            movement = movementSnooze;
        }
        [parts addObject:[NSString stringWithFormat:@"起身 %@", timeText(movement)]];
    }
    if (parts.count > 0) {
        return [parts componentsJoinedByString:@" · "];
    }

    if (self.store.todayTotal >= self.store.settings.dailyGoalMl) {
        return @"今日饮水已完成";
    }
    NSDate *water = WRNextCheckpointDate(now, self.store.settings, self.store.calendar);
    NSDate *waterSnooze = [self.store.defaults objectForKey:WRSnoozeUntilDefaultsKey];
    if ([waterSnooze isKindOfClass:NSDate.class] && [waterSnooze compare:now] == NSOrderedDescending &&
        [waterSnooze compare:water] == NSOrderedAscending) {
        water = waterSnooze;
    }
    return [NSString stringWithFormat:@"饮水 %@", timeText(water)];
}

- (void)openSystemNotificationSettings {
    NSString *bundleIdentifier = NSBundle.mainBundle.bundleIdentifier ?: @"com.tallie.waterreminder";
    NSString *urlString = [NSString stringWithFormat:
        @"x-apple.systempreferences:com.apple.Notifications-Settings.extension?bundleIdentifier=%@", bundleIdentifier];
    NSURL *url = [NSURL URLWithString:urlString];
    if (url && [NSWorkspace.sharedWorkspace openURL:url]) {
        return;
    }
    NSURL *fallback = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.notifications"];
    if (fallback) {
        [NSWorkspace.sharedWorkspace openURL:fallback];
    }
}

#pragma mark - UNUserNotificationCenterDelegate

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
       willPresentNotification:(UNNotification *)notification
         withCompletionHandler:(void (^)(UNNotificationPresentationOptions options))completionHandler {
    UNNotificationPresentationOptions options = UNNotificationPresentationOptionBanner | UNNotificationPresentationOptionList;
    if (self.store.settings.soundEnabled) {
        options |= UNNotificationPresentationOptionSound;
    }
    completionHandler(options);
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center
didReceiveNotificationResponse:(UNNotificationResponse *)response
         withCompletionHandler:(void (^)(void))completionHandler {
    NSString *actionIdentifier = response.actionIdentifier;
    UNNotificationContent *content = response.notification.request.content;
    NSString *categoryIdentifier = content.categoryIdentifier;
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([categoryIdentifier isEqualToString:WRMovementCategoryIdentifier]) {
            if ([actionIdentifier isEqualToString:WRMovementSnoozeActionIdentifier]) {
                [self snoozeMovementFromNow];
                [NSNotificationCenter.defaultCenter postNotificationName:WRDismissMovementPromptNotification object:self];
            } else if ([actionIdentifier isEqualToString:WRMovementStartActionIdentifier] ||
                       [actionIdentifier isEqualToString:UNNotificationDefaultActionIdentifier]) {
                NSInteger duration = [content.userInfo[@"duration"] integerValue];
                [NSNotificationCenter.defaultCenter postNotificationName:WRShowMovementBreakNotification
                                                                   object:self
                                                                 userInfo:@{@"duration": @(MAX(60, duration))}];
            } else if ([actionIdentifier isEqualToString:WRMovementSkipActionIdentifier]) {
                [NSNotificationCenter.defaultCenter postNotificationName:WRDismissMovementPromptNotification object:self];
            }
            return;
        }

        NSInteger expected = [content.userInfo[@"expectedMl"] integerValue];
        if ([actionIdentifier isEqualToString:WRWaterSnoozeActionIdentifier]) {
            NSDate *until = [NSDate dateWithTimeIntervalSinceNow:self.store.settings.snoozeMinutes * 60.0];
            [self.store.defaults setObject:until forKey:WRSnoozeUntilDefaultsKey];
            [self.store.defaults setInteger:MAX(expected, self.store.todayTotal) forKey:WRSnoozeExpectedDefaultsKey];
            [self scheduleNextTimer];
        } else if ([actionIdentifier isEqualToString:WRWaterOpenActionIdentifier] ||
                   [actionIdentifier isEqualToString:UNNotificationDefaultActionIdentifier]) {
            [NSNotificationCenter.defaultCenter postNotificationName:WROpenPopoverNotification object:self];
        }
    });
    completionHandler();
}

@end
