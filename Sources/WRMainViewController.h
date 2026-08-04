#import <Cocoa/Cocoa.h>

@class WRStore;
@class WRReminderScheduler;

NS_ASSUME_NONNULL_BEGIN

@interface WRMainViewController : NSViewController

- (instancetype)initWithStore:(WRStore *)store scheduler:(WRReminderScheduler *)scheduler;
- (void)refreshAnimated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
