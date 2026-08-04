#import <Foundation/Foundation.h>
#import <UserNotifications/UserNotifications.h>

@class WRStore;

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const WRNotificationStatusDidChangeNotification;
FOUNDATION_EXPORT NSNotificationName const WROpenPopoverNotification;
FOUNDATION_EXPORT NSNotificationName const WRShowEyeRestNotification;
FOUNDATION_EXPORT NSNotificationName const WRShowMovementPromptNotification;
FOUNDATION_EXPORT NSNotificationName const WRShowMovementBreakNotification;
FOUNDATION_EXPORT NSNotificationName const WRDismissMovementPromptNotification;

@interface WRReminderScheduler : NSObject <UNUserNotificationCenterDelegate>

@property (nonatomic, readonly) UNAuthorizationStatus authorizationStatus;

- (instancetype)initWithStore:(WRStore *)store;
- (void)start;
- (void)refreshAuthorizationStatus;
- (NSString *)nextReminderDescription;
- (void)snoozeMovementFromNow;
- (void)openSystemNotificationSettings;

@end

NS_ASSUME_NONNULL_END
