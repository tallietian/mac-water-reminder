#import "WRBottleView.h"
#import <QuartzCore/QuartzCore.h>

static NSColor *WRGraphiteColor(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.12 green:0.15 blue:0.16 alpha:alpha];
}

static NSColor *WRSmokeColor(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.28 green:0.33 blue:0.34 alpha:alpha];
}

static NSColor *WRCyanColor(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.32 green:0.84 blue:0.88 alpha:alpha];
}

static NSColor *WRWarmWhiteColor(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.96 green:0.95 blue:0.91 alpha:alpha];
}

@interface WRBottleView : NSView
@property (nonatomic) NSInteger cupNumber;
@property (nonatomic) NSInteger cupCapacityMl;
@property (nonatomic) NSInteger markMl;
@property (nonatomic) CGFloat displayedFraction;
@property (nonatomic) CGFloat animationStartFraction;
@property (nonatomic) CGFloat animationTargetFraction;
@property (nonatomic, strong, nullable) NSDate *animationStartDate;
@property (nonatomic, strong, nullable) NSTimer *animationTimer;
- (void)setAmountMl:(NSInteger)amountMl cupCapacity:(NSInteger)capacity mark:(NSInteger)mark animated:(BOOL)animated;
@end

@implementation WRBottleView

- (instancetype)initWithCupNumber:(NSInteger)cupNumber {
    self = [super initWithFrame:NSMakeRect(0, 0, 128, 246)];
    if (self) {
        _cupNumber = cupNumber;
        _cupCapacityMl = 1000;
        _markMl = 850;
        _displayedFraction = 0;
        self.wantsLayer = YES;
        self.layerContentsRedrawPolicy = NSViewLayerContentsRedrawOnSetNeedsDisplay;
        [self setAccessibilityElement:YES];
        [self setAccessibilityRole:NSAccessibilityGroupRole];
    }
    return self;
}

- (void)dealloc {
    [self.animationTimer invalidate];
}

- (BOOL)isOpaque {
    return NO;
}

- (void)setAmountMl:(NSInteger)amountMl cupCapacity:(NSInteger)capacity mark:(NSInteger)mark animated:(BOOL)animated {
    self.cupCapacityMl = MAX(1, capacity);
    self.markMl = MAX(0, MIN(mark, self.cupCapacityMl));
    CGFloat target = MIN(1.0, MAX(0.0, (CGFloat)amountMl / (CGFloat)self.cupCapacityMl));
    BOOL reduceMotion = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    [self.animationTimer invalidate];
    self.animationTimer = nil;
    if (!animated || reduceMotion || fabs(target - self.displayedFraction) < 0.002) {
        self.displayedFraction = target;
        [self setNeedsDisplay:YES];
    } else {
        self.animationStartFraction = self.displayedFraction;
        self.animationTargetFraction = target;
        self.animationStartDate = [NSDate date];
        __weak typeof(self) weakSelf = self;
        NSTimer *timer = [NSTimer timerWithTimeInterval:(1.0 / 60.0) repeats:YES block:^(NSTimer *timer) {
            [weakSelf advanceAnimation:timer];
        }];
        self.animationTimer = timer;
        [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
    }
    NSInteger shownAmount = (NSInteger)llround(target * self.cupCapacityMl);
    [self setAccessibilityLabel:[NSString stringWithFormat:@"第%ld杯，%ld 毫升，共 %ld 毫升",
                                 (long)self.cupNumber, (long)shownAmount, (long)self.cupCapacityMl]];
}

- (void)advanceAnimation:(NSTimer *)timer {
    if (!self.animationStartDate) {
        [timer invalidate];
        return;
    }
    NSTimeInterval elapsed = -[self.animationStartDate timeIntervalSinceNow];
    CGFloat progress = MIN(1.0, MAX(0.0, elapsed / 0.32));
    CGFloat eased = 1.0 - pow(1.0 - progress, 3.0);
    self.displayedFraction = self.animationStartFraction +
        (self.animationTargetFraction - self.animationStartFraction) * eased;
    [self setNeedsDisplay:YES];
    if (progress >= 1.0) {
        self.displayedFraction = self.animationTargetFraction;
        [timer invalidate];
        self.animationTimer = nil;
        self.animationStartDate = nil;
    }
}

- (void)drawRect:(NSRect)dirtyRect {
    [super drawRect:dirtyRect];
    NSRect bounds = self.bounds;
    NSRect body = NSMakeRect(19, 27, NSWidth(bounds) - 38, NSHeight(bounds) - 91);
    NSRect inner = NSInsetRect(body, 4.0, 4.0);
    CGFloat radius = 19.0;

    NSBezierPath *bodyPath = [NSBezierPath bezierPathWithRoundedRect:body xRadius:radius yRadius:radius];
    [WRSmokeColor(0.37) setFill];
    [bodyPath fill];

    [NSGraphicsContext saveGraphicsState];
    NSBezierPath *clipPath = [NSBezierPath bezierPathWithRoundedRect:inner xRadius:radius - 3 yRadius:radius - 3];
    [clipPath addClip];
    CGFloat waterHeight = floor(NSHeight(inner) * self.displayedFraction);
    if (waterHeight > 0) {
        NSRect waterRect = NSMakeRect(NSMinX(inner), NSMinY(inner), NSWidth(inner), waterHeight);
        NSGradient *waterGradient = [[NSGradient alloc] initWithStartingColor:WRCyanColor(0.82)
                                                                  endingColor:[NSColor colorWithCalibratedRed:0.16 green:0.57 blue:0.63 alpha:0.58]];
        [waterGradient drawInRect:waterRect angle:90];
        [WRCyanColor(0.75) setStroke];
        NSBezierPath *surface = [NSBezierPath bezierPath];
        surface.lineWidth = 1.2;
        [surface moveToPoint:NSMakePoint(NSMinX(inner) + 3, NSMaxY(waterRect) - 0.5)];
        [surface lineToPoint:NSMakePoint(NSMaxX(inner) - 3, NSMaxY(waterRect) - 0.5)];
        [surface stroke];
    }
    [NSGraphicsContext restoreGraphicsState];

    [WRWarmWhiteColor(0.32) setStroke];
    bodyPath.lineWidth = 1.4;
    [bodyPath stroke];

    NSBezierPath *highlight = [NSBezierPath bezierPath];
    highlight.lineWidth = 2.1;
    highlight.lineCapStyle = NSLineCapStyleRound;
    [highlight moveToPoint:NSMakePoint(NSMinX(body) + 12, NSMinY(body) + 25)];
    [highlight curveToPoint:NSMakePoint(NSMinX(body) + 16, NSMaxY(body) - 27)
              controlPoint1:NSMakePoint(NSMinX(body) + 8, NSMidY(body))
              controlPoint2:NSMakePoint(NSMinX(body) + 13, NSMaxY(body) - 46)];
    [WRWarmWhiteColor(0.27) setStroke];
    [highlight stroke];

    CGFloat markFraction = MIN(1.0, MAX(0.0, (CGFloat)self.markMl / (CGFloat)MAX(1, self.cupCapacityMl)));
    CGFloat markY = NSMinY(inner) + NSHeight(inner) * markFraction;
    [WRWarmWhiteColor(0.78) setStroke];
    NSBezierPath *markLine = [NSBezierPath bezierPath];
    markLine.lineWidth = 1.5;
    [markLine moveToPoint:NSMakePoint(NSMaxX(body) - 32, markY)];
    [markLine lineToPoint:NSMakePoint(NSMaxX(body) - 10, markY)];
    [markLine stroke];

    NSDictionary *markAttributes = @{
        NSFontAttributeName: [NSFont systemFontOfSize:9 weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName: WRWarmWhiteColor(0.86),
    };
    NSString *markText = [NSString stringWithFormat:@"%ld", (long)self.markMl];
    NSSize markSize = [markText sizeWithAttributes:markAttributes];
    [markText drawAtPoint:NSMakePoint(NSMaxX(body) - 35 - markSize.width, markY - markSize.height / 2.0)
           withAttributes:markAttributes];

    for (NSInteger index = 1; index <= 4; index++) {
        CGFloat tickY = NSMinY(inner) + NSHeight(inner) * ((CGFloat)index / 5.0);
        NSBezierPath *tick = [NSBezierPath bezierPath];
        tick.lineWidth = 1.0;
        [tick moveToPoint:NSMakePoint(NSMaxX(body) - 20, tickY)];
        [tick lineToPoint:NSMakePoint(NSMaxX(body) - 10, tickY)];
        [WRWarmWhiteColor(0.46) setStroke];
        [tick stroke];
    }

    NSRect cap = NSMakeRect(NSMinX(body) - 3, NSMaxY(body) - 3, NSWidth(body) + 6, 31);
    NSBezierPath *capPath = [NSBezierPath bezierPathWithRoundedRect:cap xRadius:10 yRadius:10];
    [WRGraphiteColor(0.98) setFill];
    [capPath fill];
    [WRWarmWhiteColor(0.18) setStroke];
    capPath.lineWidth = 1;
    [capPath stroke];

    NSRect button = NSMakeRect(NSMidX(cap) - 15, NSMidY(cap) - 7, 30, 14);
    NSBezierPath *buttonPath = [NSBezierPath bezierPathWithRoundedRect:button xRadius:5 yRadius:5];
    [WRWarmWhiteColor(0.96) setFill];
    [buttonPath fill];

    NSRect nozzle = NSMakeRect(NSMidX(cap) - 12, NSMaxY(cap) - 1, 24, 18);
    NSBezierPath *nozzlePath = [NSBezierPath bezierPathWithRoundedRect:nozzle xRadius:7 yRadius:7];
    [WRSmokeColor(0.82) setFill];
    [nozzlePath fill];
    [WRWarmWhiteColor(0.25) setStroke];
    [nozzlePath stroke];

    NSBezierPath *handle = [NSBezierPath bezierPath];
    handle.lineWidth = 5.0;
    handle.lineCapStyle = NSLineCapStyleRound;
    [handle moveToPoint:NSMakePoint(NSMinX(cap) + 10, NSMaxY(cap) + 5)];
    [handle curveToPoint:NSMakePoint(NSMaxX(cap) - 10, NSMaxY(cap) + 5)
           controlPoint1:NSMakePoint(NSMinX(cap) + 13, NSMaxY(cap) + 31)
           controlPoint2:NSMakePoint(NSMaxX(cap) - 13, NSMaxY(cap) + 31)];
    [WRGraphiteColor(0.94) setStroke];
    [handle stroke];

    NSString *cupLabel = [NSString stringWithFormat:@"第 %ld 杯", (long)self.cupNumber];
    NSDictionary *labelAttributes = @{
        NSFontAttributeName: [NSFont systemFontOfSize:11 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName: WRWarmWhiteColor(0.66),
    };
    NSSize labelSize = [cupLabel sizeWithAttributes:labelAttributes];
    [cupLabel drawAtPoint:NSMakePoint(NSMidX(bounds) - labelSize.width / 2.0, 5)
           withAttributes:labelAttributes];
}

@end

@interface WRBottlePairView ()
@property (nonatomic, strong) WRBottleView *firstBottle;
@property (nonatomic, strong) WRBottleView *secondBottle;
@property (nonatomic, strong) NSTextField *overflowLabel;
@end

@implementation WRBottlePairView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        _firstBottle = [[WRBottleView alloc] initWithCupNumber:1];
        _secondBottle = [[WRBottleView alloc] initWithCupNumber:2];
        _overflowLabel = [NSTextField labelWithString:@""];
        _overflowLabel.font = [NSFont systemFontOfSize:11 weight:NSFontWeightSemibold];
        _overflowLabel.textColor = WRCyanColor(0.92);
        _overflowLabel.alignment = NSTextAlignmentCenter;
        _overflowLabel.hidden = YES;

        NSStackView *bottles = [NSStackView stackViewWithViews:@[_firstBottle, _secondBottle]];
        bottles.orientation = NSUserInterfaceLayoutOrientationHorizontal;
        bottles.spacing = 20;
        bottles.alignment = NSLayoutAttributeCenterY;
        bottles.translatesAutoresizingMaskIntoConstraints = NO;
        _firstBottle.translatesAutoresizingMaskIntoConstraints = NO;
        _secondBottle.translatesAutoresizingMaskIntoConstraints = NO;
        _overflowLabel.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:bottles];
        [self addSubview:_overflowLabel];
        [NSLayoutConstraint activateConstraints:@[
            [bottles.topAnchor constraintEqualToAnchor:self.topAnchor],
            [bottles.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [_firstBottle.widthAnchor constraintEqualToConstant:128],
            [_firstBottle.heightAnchor constraintEqualToConstant:246],
            [_secondBottle.widthAnchor constraintEqualToConstant:128],
            [_secondBottle.heightAnchor constraintEqualToConstant:246],
            [_overflowLabel.topAnchor constraintEqualToAnchor:bottles.bottomAnchor constant:-1],
            [_overflowLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [_overflowLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
            [_overflowLabel.bottomAnchor constraintLessThanOrEqualToAnchor:self.bottomAnchor],
        ]];
    }
    return self;
}

- (void)updateTotal:(NSInteger)totalMl goal:(NSInteger)goalMl cupCapacity:(NSInteger)cupCapacityMl
               mark:(NSInteger)markMl animated:(BOOL)animated {
    NSInteger capacity = MAX(1, cupCapacityMl);
    NSInteger first = MIN(MAX(totalMl, 0), capacity);
    NSInteger second = MIN(MAX(totalMl - capacity, 0), capacity);
    [self.firstBottle setAmountMl:first cupCapacity:capacity mark:markMl animated:animated];
    [self.secondBottle setAmountMl:second cupCapacity:capacity mark:markMl animated:animated];
    NSInteger over = MAX(0, totalMl - goalMl);
    self.overflowLabel.hidden = over == 0;
    self.overflowLabel.stringValue = over > 0 ? [NSString stringWithFormat:@"已超出目标 %ld ml", (long)over] : @"";
    [self setAccessibilityLabel:[NSString stringWithFormat:@"今日已喝 %ld 毫升，目标 %ld 毫升",
                                 (long)totalMl, (long)goalMl]];
}

@end

@interface WRHistoryView ()
@property (nonatomic, copy) NSArray<NSDictionary *> *dayTotals;
@property (nonatomic) NSInteger goalMl;
@end

@implementation WRHistoryView

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        _dayTotals = @[];
        _goalMl = 2000;
        self.wantsLayer = YES;
        [self setAccessibilityElement:YES];
        [self setAccessibilityRole:NSAccessibilityGroupRole];
    }
    return self;
}

- (void)updateDayTotals:(NSArray<NSDictionary *> *)dayTotals goal:(NSInteger)goalMl {
    self.dayTotals = [dayTotals copy];
    self.goalMl = MAX(1, goalMl);
    NSInteger completed = 0;
    NSInteger eyeDue = 0;
    NSInteger eyeCompleted = 0;
    NSInteger movementDue = 0;
    NSInteger movementCompleted = 0;
    for (NSDictionary *day in dayTotals) {
        if ([day[@"totalMl"] integerValue] >= self.goalMl) {
            completed++;
        }
        eyeDue += [day[@"eyeDue"] integerValue];
        eyeCompleted += [day[@"eyeCompleted"] integerValue];
        movementDue += [day[@"movementDue"] integerValue];
        movementCompleted += [day[@"movementCompleted"] integerValue];
    }
    [self setAccessibilityLabel:[NSString stringWithFormat:
        @"最近七天有 %ld 天完成饮水目标，护眼完成 %ld 次，共提醒 %ld 次，起身完成 %ld 次，共提醒 %ld 次",
        (long)completed, (long)eyeCompleted, (long)eyeDue,
        (long)movementCompleted, (long)movementDue]];
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect {
    [super drawRect:dirtyRect];
    if (self.dayTotals.count == 0) {
        return;
    }
    CGFloat width = NSWidth(self.bounds);
    CGFloat columnWidth = MIN(43.0, (width - 24.0) / 7.0);
    CGFloat totalWidth = columnWidth * 7.0;
    CGFloat startX = (width - totalWidth) / 2.0;
    CGFloat barY = 56.0;
    CGFloat barHeight = MIN(150.0, NSHeight(self.bounds) - 101.0);
    CGFloat barWidth = 23.0;
    NSDateFormatter *weekdayFormatter = [[NSDateFormatter alloc] init];
    weekdayFormatter.locale = [NSLocale localeWithLocaleIdentifier:@"zh_CN"];
    weekdayFormatter.dateFormat = @"EEE";
    NSString *todayKey = nil;
    if (self.dayTotals.lastObject) {
        todayKey = self.dayTotals.lastObject[@"dateKey"];
    }

    [self.dayTotals enumerateObjectsUsingBlock:^(NSDictionary *day, NSUInteger index, BOOL *stop) {
        (void)stop;
        CGFloat centerX = startX + columnWidth * index + columnWidth / 2.0;
        NSRect bar = NSMakeRect(centerX - barWidth / 2.0, barY, barWidth, barHeight);
        NSBezierPath *outline = [NSBezierPath bezierPathWithRoundedRect:bar xRadius:8 yRadius:8];
        [WRSmokeColor(0.34) setFill];
        [outline fill];
        [WRWarmWhiteColor(0.22) setStroke];
        outline.lineWidth = 1;
        [outline stroke];

        NSInteger total = [day[@"totalMl"] integerValue];
        CGFloat fraction = MIN(1.0, MAX(0.0, (CGFloat)total / (CGFloat)self.goalMl));
        NSRect inner = NSInsetRect(bar, 2.5, 2.5);
        CGFloat fillHeight = NSHeight(inner) * fraction;
        if (fillHeight > 0) {
            [NSGraphicsContext saveGraphicsState];
            [[NSBezierPath bezierPathWithRoundedRect:inner xRadius:6 yRadius:6] addClip];
            [WRCyanColor([day[@"dateKey"] isEqualToString:todayKey] ? 0.90 : 0.62) setFill];
            NSRectFill(NSMakeRect(NSMinX(inner), NSMinY(inner), NSWidth(inner), fillHeight));
            [NSGraphicsContext restoreGraphicsState];
        }

        NSString *totalText = total >= 1000 ? [NSString stringWithFormat:@"%.1fL", total / 1000.0]
                                             : [NSString stringWithFormat:@"%ld", (long)total];
        NSDictionary *totalAttributes = @{
            NSFontAttributeName: [NSFont monospacedDigitSystemFontOfSize:9 weight:NSFontWeightSemibold],
            NSForegroundColorAttributeName: total >= self.goalMl ? WRCyanColor(0.95) : WRWarmWhiteColor(0.68),
        };
        NSSize totalSize = [totalText sizeWithAttributes:totalAttributes];
        [totalText drawAtPoint:NSMakePoint(centerX - totalSize.width / 2.0, NSMaxY(bar) + 7)
                withAttributes:totalAttributes];

        NSDate *date = day[@"date"];
        NSString *weekday = [date isKindOfClass:NSDate.class] ? [weekdayFormatter stringFromDate:date] : @"–";
        NSDictionary *dayAttributes = @{
            NSFontAttributeName: [NSFont systemFontOfSize:10 weight:[day[@"dateKey"] isEqualToString:todayKey] ? NSFontWeightSemibold : NSFontWeightRegular],
            NSForegroundColorAttributeName: [day[@"dateKey"] isEqualToString:todayKey] ? WRWarmWhiteColor(0.95) : WRWarmWhiteColor(0.55),
        };
        NSSize daySize = [weekday sizeWithAttributes:dayAttributes];
        [weekday drawAtPoint:NSMakePoint(centerX - daySize.width / 2.0, 34) withAttributes:dayAttributes];

        NSInteger eyeDue = [day[@"eyeDue"] integerValue];
        NSInteger eyeCompleted = [day[@"eyeCompleted"] integerValue];
        NSInteger movementDue = [day[@"movementDue"] integerValue];
        NSInteger movementCompleted = [day[@"movementCompleted"] integerValue];
        CGFloat eyeFraction = eyeDue > 0 ? MIN(1.0, (CGFloat)eyeCompleted / (CGFloat)eyeDue) : 0.0;
        CGFloat movementFraction = movementDue > 0 ? MIN(1.0, (CGFloat)movementCompleted / (CGFloat)movementDue) : 0.0;
        NSRect eyeTrack = NSMakeRect(centerX - 11.0, 20.0, 22.0, 4.0);
        NSRect movementTrack = NSMakeRect(centerX - 11.0, 11.0, 22.0, 4.0);
        for (NSValue *value in @[[NSValue valueWithRect:eyeTrack], [NSValue valueWithRect:movementTrack]]) {
            NSBezierPath *track = [NSBezierPath bezierPathWithRoundedRect:value.rectValue xRadius:2 yRadius:2];
            [WRWarmWhiteColor(0.16) setFill];
            [track fill];
        }
        if (eyeFraction > 0) {
            [WRCyanColor(0.86) setFill];
            [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(NSMinX(eyeTrack), NSMinY(eyeTrack),
                                                               NSWidth(eyeTrack) * eyeFraction, NSHeight(eyeTrack))
                                             xRadius:2 yRadius:2] fill];
        }
        if (movementFraction > 0) {
            [[NSColor colorWithCalibratedRed:0.98 green:0.66 blue:0.38 alpha:0.86] setFill];
            [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(NSMinX(movementTrack), NSMinY(movementTrack),
                                                               NSWidth(movementTrack) * movementFraction,
                                                               NSHeight(movementTrack))
                                             xRadius:2 yRadius:2] fill];
        }
    }];
}

@end
