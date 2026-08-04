#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface WRBottlePairView : NSView

- (void)updateTotal:(NSInteger)totalMl
               goal:(NSInteger)goalMl
        cupCapacity:(NSInteger)cupCapacityMl
               mark:(NSInteger)markMl
           animated:(BOOL)animated;

@end

@interface WRHistoryView : NSView

- (void)updateDayTotals:(NSArray<NSDictionary *> *)dayTotals goal:(NSInteger)goalMl;

@end

NS_ASSUME_NONNULL_END
