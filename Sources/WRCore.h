#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const WRStoreDidChangeNotification;
FOUNDATION_EXPORT NSNotificationName const WRSettingsDidChangeNotification;

FOUNDATION_EXPORT NSString * const WRRecordsDefaultsKey;
FOUNDATION_EXPORT NSString * const WRWellnessRecordsDefaultsKey;
FOUNDATION_EXPORT NSString * const WRLastCheckpointDefaultsKey;
FOUNDATION_EXPORT NSString * const WRSnoozeUntilDefaultsKey;
FOUNDATION_EXPORT NSString * const WRSnoozeExpectedDefaultsKey;
FOUNDATION_EXPORT NSString * const WRLastEyeReminderDefaultsKey;
FOUNDATION_EXPORT NSString * const WRLastMovementReminderDefaultsKey;
FOUNDATION_EXPORT NSString * const WRMovementSnoozeUntilDefaultsKey;

FOUNDATION_EXPORT NSString * const WRWellnessTypeEye;
FOUNDATION_EXPORT NSString * const WRWellnessTypeMovement;

@interface WRSettings : NSObject <NSCopying>

@property (nonatomic) NSInteger dailyGoalMl;
@property (nonatomic) NSInteger cupCapacityMl;
@property (nonatomic) NSInteger markMl;
@property (nonatomic) NSInteger activeStartMinute;
@property (nonatomic) NSInteger lunchStartMinute;
@property (nonatomic) NSInteger afternoonStartMinute;
@property (nonatomic) NSInteger activeEndMinute;
@property (nonatomic) NSInteger intervalMinutes;
@property (nonatomic) NSInteger snoozeMinutes;
@property (nonatomic) NSInteger eyeIntervalMinutes;
@property (nonatomic) NSInteger eyeBreakSeconds;
@property (nonatomic) NSInteger movementIntervalMinutes;
@property (nonatomic) NSInteger movementBreakMinutes;
@property (nonatomic) NSInteger movementSnoozeMinutes;
@property (nonatomic) BOOL eyeRemindersEnabled;
@property (nonatomic) BOOL movementRemindersEnabled;
@property (nonatomic) BOOL soundEnabled;
@property (nonatomic) BOOL showInDock;
@property (nonatomic) BOOL launchAtLogin;

+ (void)registerDefaultsInUserDefaults:(NSUserDefaults *)defaults;
+ (instancetype)loadFromUserDefaults:(NSUserDefaults *)defaults;
- (void)saveToUserDefaults:(NSUserDefaults *)defaults;
- (BOOL)validateWithMessage:(NSString * _Nullable * _Nullable)message;

@end

typedef NS_ENUM(NSInteger, WRCheckpointKind) {
    WRCheckpointKindStart = 0,
    WRCheckpointKindProgress = 1,
    WRCheckpointKindFinal = 2,
};

@interface WRCheckpoint : NSObject

@property (nonatomic, strong) NSDate *date;
@property (nonatomic) WRCheckpointKind kind;
@property (nonatomic) NSInteger expectedMl;
@property (nonatomic, copy) NSString *identifier;

@end

FOUNDATION_EXPORT NSString *WRDateKey(NSDate *date, NSCalendar *calendar);
FOUNDATION_EXPORT NSDate *WRDateAtMinuteOfDay(NSDate *day, NSInteger minuteOfDay, NSCalendar *calendar);
FOUNDATION_EXPORT NSArray<NSString *> *WRLastSevenDateKeys(NSDate *date, NSCalendar *calendar);
FOUNDATION_EXPORT NSInteger WRTotalForEntries(NSArray<NSDictionary *> *entries);
FOUNDATION_EXPORT NSInteger WRTotalForDateKey(NSDictionary<NSString *, NSArray<NSDictionary *> *> *records, NSString *dateKey);
FOUNDATION_EXPORT NSDictionary<NSString *, NSArray<NSDictionary *> *> *WRPrunedRecords(NSDictionary *records, NSDate *date, NSCalendar *calendar);
FOUNDATION_EXPORT NSDictionary<NSString *, NSDictionary *> *WRPrunedWellnessRecords(NSDictionary *records, NSDate *date, NSCalendar *calendar);
FOUNDATION_EXPORT WRCheckpoint * _Nullable WRLatestCheckpoint(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSDate *WRNextCheckpointDate(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSInteger WRExpectedAmountAtDate(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSInteger WRTotalActiveMinutes(WRSettings *settings);
FOUNDATION_EXPORT NSInteger WRActiveMinutesElapsedAtDate(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT BOOL WRIsDateInsideWorkSession(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSDate * _Nullable WRLatestEyeReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSDate *WRNextEyeReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSDate * _Nullable WRLatestMovementReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSDate *WRNextMovementReminderDate(NSDate *date, WRSettings *settings, NSCalendar *calendar);
FOUNDATION_EXPORT NSString *WRReminderIdentifier(NSString *prefix, NSDate *date, NSCalendar *calendar);

@interface WRStore : NSObject

@property (nonatomic, strong, readonly) NSUserDefaults *defaults;
@property (nonatomic, strong, readonly) NSCalendar *calendar;
@property (nonatomic, strong) WRSettings *settings;

- (instancetype)initWithUserDefaults:(NSUserDefaults *)defaults;
- (NSInteger)todayTotal;
- (NSArray<NSDictionary *> *)todayEntries;
- (void)addAmount:(NSInteger)amountMl;
- (BOOL)undoLastEntry;
- (NSArray<NSDictionary *> *)lastSevenDayTotals;
- (NSDictionary<NSString *, NSNumber *> *)todayWellnessSummary;
- (void)recordWellnessDueForType:(NSString *)type;
- (void)recordWellnessCompletionForType:(NSString *)type;
- (void)saveSettings:(WRSettings *)settings;
- (void)refreshForNewDayIfNeeded;
- (void)pruneOldRecords;

@end

NS_ASSUME_NONNULL_END
