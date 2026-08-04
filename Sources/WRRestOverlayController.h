#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^WRRestCompletionHandler)(BOOL completed);
typedef void (^WRRestActionHandler)(void);

@interface WRRestOverlayController : NSObject

- (void)showEyeRestWithDuration:(NSTimeInterval)duration
                     completion:(WRRestCompletionHandler)completion;
- (void)showMovementPromptWithBreakDuration:(NSTimeInterval)duration
                              snoozeMinutes:(NSInteger)snoozeMinutes
                             waterShortfall:(NSInteger)waterShortfall
                                startHandler:(WRRestActionHandler)startHandler
                               snoozeHandler:(WRRestActionHandler)snoozeHandler;
- (void)showMovementBreakWithDuration:(NSTimeInterval)duration
                           completion:(WRRestCompletionHandler)completion;
- (void)dismissMovementPrompt;
- (void)dismiss;

@end

NS_ASSUME_NONNULL_END
