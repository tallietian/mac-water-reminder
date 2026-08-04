#import "WRRestOverlayController.h"
#import <QuartzCore/QuartzCore.h>

static NSColor *WROverlayCyan(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.32 green:0.84 blue:0.88 alpha:alpha];
}

static NSColor *WROverlayWarmWhite(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.96 green:0.95 blue:0.91 alpha:alpha];
}

static NSColor *WROverlayGraphite(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.10 green:0.13 blue:0.14 alpha:alpha];
}

typedef NS_ENUM(NSInteger, WRRestKind) {
    WRRestKindEye = 0,
    WRRestKindMovementPrompt = 1,
    WRRestKindMovementBreak = 2,
};

@interface WRRestPanel : NSPanel
@end

@implementation WRRestPanel
- (BOOL)canBecomeKeyWindow { return YES; }
@end

@interface WRRestOverlayController ()
@property (nonatomic, strong) WRRestPanel *panel;
@property (nonatomic, strong) NSVisualEffectView *materialView;
@property (nonatomic, strong) NSImageView *symbolView;
@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *detailLabel;
@property (nonatomic, strong) NSTextField *countdownLabel;
@property (nonatomic, strong) NSButton *primaryButton;
@property (nonatomic, strong) NSButton *secondaryButton;
@property (nonatomic, strong) NSButton *dismissButton;
@property (nonatomic, strong, nullable) NSTimer *timer;
@property (nonatomic, strong, nullable) NSDate *endDate;
@property (nonatomic, copy, nullable) WRRestCompletionHandler completion;
@property (nonatomic, copy, nullable) WRRestActionHandler primaryAction;
@property (nonatomic, copy, nullable) WRRestActionHandler secondaryAction;
@property (nonatomic) WRRestKind kind;
@property (nonatomic) BOOL finishing;
@end

@implementation WRRestOverlayController

- (instancetype)init {
    self = [super init];
    if (self) {
        [self buildPanel];
    }
    return self;
}

- (void)dealloc {
    [self.timer invalidate];
}

- (void)buildPanel {
    NSRect frame = NSMakeRect(0, 0, 352, 174);
    self.panel = [[WRRestPanel alloc] initWithContentRect:frame
                                                styleMask:(NSWindowStyleMaskBorderless |
                                                           NSWindowStyleMaskNonactivatingPanel)
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
    self.panel.level = NSFloatingWindowLevel;
    self.panel.opaque = NO;
    self.panel.backgroundColor = NSColor.clearColor;
    self.panel.hasShadow = YES;
    self.panel.hidesOnDeactivate = NO;
    self.panel.becomesKeyOnlyIfNeeded = YES;
    self.panel.collectionBehavior = NSWindowCollectionBehaviorTransient |
        NSWindowCollectionBehaviorMoveToActiveSpace;

    self.materialView = [[NSVisualEffectView alloc] initWithFrame:frame];
    self.materialView.material = NSVisualEffectMaterialHUDWindow;
    self.materialView.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    self.materialView.state = NSVisualEffectStateActive;
    self.materialView.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    self.materialView.wantsLayer = YES;
    self.materialView.layer.cornerRadius = 18;
    self.materialView.layer.masksToBounds = YES;
    self.panel.contentView = self.materialView;

    self.symbolView = [[NSImageView alloc] initWithFrame:NSZeroRect];
    self.symbolView.imageScaling = NSImageScaleProportionallyUpOrDown;
    self.symbolView.contentTintColor = WROverlayCyan(0.98);
    self.symbolView.translatesAutoresizingMaskIntoConstraints = NO;

    self.titleLabel = [NSTextField labelWithString:@""];
    self.titleLabel.font = [NSFont systemFontOfSize:17 weight:NSFontWeightSemibold];
    self.titleLabel.textColor = WROverlayWarmWhite(0.98);
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.detailLabel = [NSTextField wrappingLabelWithString:@""];
    self.detailLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.detailLabel.textColor = WROverlayWarmWhite(0.66);
    self.detailLabel.maximumNumberOfLines = 2;
    self.detailLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.countdownLabel = [NSTextField labelWithString:@""];
    self.countdownLabel.font = [NSFont monospacedDigitSystemFontOfSize:20 weight:NSFontWeightSemibold];
    self.countdownLabel.textColor = WROverlayCyan(0.96);
    self.countdownLabel.alignment = NSTextAlignmentRight;
    self.countdownLabel.translatesAutoresizingMaskIntoConstraints = NO;

    self.primaryButton = [NSButton buttonWithTitle:@"开始活动" target:self action:@selector(primaryButtonPressed:)];
    self.primaryButton.bezelStyle = NSBezelStyleRounded;
    self.primaryButton.controlSize = NSControlSizeRegular;
    self.primaryButton.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    self.primaryButton.contentTintColor = WROverlayWarmWhite(0.98);
    self.primaryButton.translatesAutoresizingMaskIntoConstraints = NO;

    self.secondaryButton = [NSButton buttonWithTitle:@"稍后提醒" target:self action:@selector(secondaryButtonPressed:)];
    self.secondaryButton.bezelStyle = NSBezelStyleRounded;
    self.secondaryButton.controlSize = NSControlSizeRegular;
    self.secondaryButton.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    self.secondaryButton.contentTintColor = WROverlayWarmWhite(0.84);
    self.secondaryButton.translatesAutoresizingMaskIntoConstraints = NO;

    self.dismissButton = [NSButton buttonWithTitle:@"跳过" target:self action:@selector(dismissButtonPressed:)];
    self.dismissButton.bezelStyle = NSBezelStyleInline;
    self.dismissButton.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    self.dismissButton.contentTintColor = WROverlayWarmWhite(0.58);
    self.dismissButton.translatesAutoresizingMaskIntoConstraints = NO;

    [self.materialView addSubview:self.symbolView];
    [self.materialView addSubview:self.titleLabel];
    [self.materialView addSubview:self.detailLabel];
    [self.materialView addSubview:self.countdownLabel];
    [self.materialView addSubview:self.primaryButton];
    [self.materialView addSubview:self.secondaryButton];
    [self.materialView addSubview:self.dismissButton];
    [NSLayoutConstraint activateConstraints:@[
        [self.symbolView.leadingAnchor constraintEqualToAnchor:self.materialView.leadingAnchor constant:18],
        [self.symbolView.topAnchor constraintEqualToAnchor:self.materialView.topAnchor constant:20],
        [self.symbolView.widthAnchor constraintEqualToConstant:30],
        [self.symbolView.heightAnchor constraintEqualToConstant:30],
        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.symbolView.trailingAnchor constant:12],
        [self.titleLabel.topAnchor constraintEqualToAnchor:self.materialView.topAnchor constant:18],
        [self.countdownLabel.trailingAnchor constraintEqualToAnchor:self.materialView.trailingAnchor constant:-18],
        [self.countdownLabel.centerYAnchor constraintEqualToAnchor:self.titleLabel.centerYAnchor],
        [self.countdownLabel.widthAnchor constraintGreaterThanOrEqualToConstant:56],
        [self.titleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.countdownLabel.leadingAnchor constant:-10],
        [self.detailLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.detailLabel.trailingAnchor constraintEqualToAnchor:self.materialView.trailingAnchor constant:-18],
        [self.detailLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:7],
        [self.detailLabel.bottomAnchor constraintLessThanOrEqualToAnchor:self.primaryButton.topAnchor constant:-8],
        [self.primaryButton.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.primaryButton.bottomAnchor constraintEqualToAnchor:self.materialView.bottomAnchor constant:-14],
        [self.primaryButton.widthAnchor constraintEqualToConstant:104],
        [self.secondaryButton.leadingAnchor constraintEqualToAnchor:self.primaryButton.trailingAnchor constant:8],
        [self.secondaryButton.centerYAnchor constraintEqualToAnchor:self.primaryButton.centerYAnchor],
        [self.secondaryButton.widthAnchor constraintEqualToConstant:96],
        [self.dismissButton.trailingAnchor constraintEqualToAnchor:self.materialView.trailingAnchor constant:-16],
        [self.dismissButton.centerYAnchor constraintEqualToAnchor:self.primaryButton.centerYAnchor],
    ]];
    [self.materialView setAccessibilityElement:YES];
    [self.materialView setAccessibilityRole:NSAccessibilityGroupRole];
}

- (void)showEyeRestWithDuration:(NSTimeInterval)duration
                     completion:(WRRestCompletionHandler)completion {
    if (self.panel.isVisible && self.kind != WRRestKindEye) {
        completion(NO);
        return;
    }
    [self showKind:WRRestKindEye duration:MAX(20.0, duration) completion:completion];
}

- (void)showMovementPromptWithBreakDuration:(NSTimeInterval)duration
                              snoozeMinutes:(NSInteger)snoozeMinutes
                             waterShortfall:(NSInteger)waterShortfall
                                startHandler:(WRRestActionHandler)startHandler
                               snoozeHandler:(WRRestActionHandler)snoozeHandler {
    if (self.panel.isVisible && self.kind == WRRestKindMovementBreak) {
        return;
    }
    if (self.panel.isVisible) {
        [self finishCompleted:NO];
    }
    self.finishing = NO;
    self.kind = WRRestKindMovementPrompt;
    self.completion = nil;
    self.primaryAction = [startHandler copy];
    self.secondaryAction = [snoozeHandler copy];

    self.symbolView.image = [NSImage imageWithSystemSymbolName:@"figure.stand" accessibilityDescription:nil];
    self.titleLabel.stringValue = @"现在站起来";
    NSString *movementText = [NSString stringWithFormat:@"离开椅子，开始 %ld 分钟活动。",
                              (long)MAX(1, (NSInteger)round(duration / 60.0))];
    self.detailLabel.stringValue = waterShortfall > 0 ?
        [NSString stringWithFormat:@"%@ 饮水进度还差 %ld ml。", movementText, (long)waterShortfall] : movementText;
    self.primaryButton.title = [NSString stringWithFormat:@"开始 %ld 分钟",
                                (long)MAX(1, (NSInteger)round(duration / 60.0))];
    self.secondaryButton.title = [NSString stringWithFormat:@"稍后 %ld 分钟", (long)MAX(1, snoozeMinutes)];
    self.dismissButton.title = @"跳过";
    self.primaryButton.hidden = NO;
    self.secondaryButton.hidden = NO;
    [self.materialView setAccessibilityLabel:@"现在站起来活动"];
    [self presentForDuration:60.0];
}

- (void)showMovementBreakWithDuration:(NSTimeInterval)duration
                           completion:(WRRestCompletionHandler)completion {
    [self showKind:WRRestKindMovementBreak duration:MAX(60.0, duration) completion:completion];
}

- (void)showKind:(WRRestKind)kind duration:(NSTimeInterval)duration
      completion:(WRRestCompletionHandler)completion {
    if (self.panel.isVisible) {
        [self finishCompleted:NO];
    }
    self.finishing = NO;
    self.kind = kind;
    self.completion = [completion copy];
    self.primaryAction = nil;
    self.secondaryAction = nil;

    NSString *symbolName = kind == WRRestKindEye ? @"eye" : @"figure.walk";
    self.symbolView.image = [NSImage imageWithSystemSymbolName:symbolName accessibilityDescription:nil];
    self.titleLabel.stringValue = kind == WRRestKindEye ? @"护眼休息" : @"正在活动";
    self.detailLabel.stringValue = kind == WRRestKindEye ?
        @"把视线移到约 6 米外，缓慢、完整地眨眼。" : @"继续走动，轻轻放松肩颈和腰部。";
    self.dismissButton.title = kind == WRRestKindEye ? @"跳过" : @"提前结束";
    self.primaryButton.hidden = YES;
    self.secondaryButton.hidden = YES;
    [self.materialView setAccessibilityLabel:kind == WRRestKindEye ? @"护眼休息倒计时" : @"起身活动倒计时"];
    [self presentForDuration:duration];
}

- (void)presentForDuration:(NSTimeInterval)duration {
    self.endDate = [NSDate dateWithTimeIntervalSinceNow:duration];
    [self applyAccessibilityAppearance];
    [self updateCountdown];
    [self positionPanel];

    [self.timer invalidate];
    __weak typeof(self) weakSelf = self;
    self.timer = [NSTimer timerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *timer) {
        (void)timer;
        [weakSelf updateCountdown];
    }];
    self.timer.tolerance = 0.15;
    [[NSRunLoop mainRunLoop] addTimer:self.timer forMode:NSRunLoopCommonModes];

    self.panel.alphaValue = 0.0;
    [self.panel orderFrontRegardless];
    if (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion) {
        self.panel.alphaValue = 1.0;
    } else {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
            context.duration = 0.18;
            context.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
            self.panel.animator.alphaValue = 1.0;
        } completionHandler:nil];
    }
}

- (void)positionPanel {
    NSScreen *screen = NSScreen.mainScreen ?: NSScreen.screens.firstObject;
    if (!screen) {
        return;
    }
    NSRect visible = screen.visibleFrame;
    NSRect frame = self.panel.frame;
    frame.origin.x = NSMaxX(visible) - NSWidth(frame) - 18;
    frame.origin.y = NSMaxY(visible) - NSHeight(frame) - 18;
    [self.panel setFrame:frame display:NO];
}

- (void)updateCountdown {
    if (!self.endDate || self.finishing) {
        return;
    }
    NSInteger seconds = MAX(0, (NSInteger)ceil([self.endDate timeIntervalSinceNow]));
    if (self.kind == WRRestKindEye || self.kind == WRRestKindMovementPrompt) {
        self.countdownLabel.stringValue = [NSString stringWithFormat:@"%ld 秒", (long)seconds];
    } else {
        self.countdownLabel.stringValue = [NSString stringWithFormat:@"%02ld:%02ld",
                                           (long)(seconds / 60), (long)(seconds % 60)];
    }
    [self.countdownLabel setAccessibilityValue:self.countdownLabel.stringValue];
    if (seconds <= 0) {
        [self finishCompleted:self.kind != WRRestKindMovementPrompt];
    }
}

- (void)primaryButtonPressed:(id)sender {
    (void)sender;
    WRRestActionHandler action = self.primaryAction;
    [self finishCompleted:NO];
    if (action) {
        action();
    }
}

- (void)secondaryButtonPressed:(id)sender {
    (void)sender;
    WRRestActionHandler action = self.secondaryAction;
    [self finishCompleted:NO];
    if (action) {
        action();
    }
}

- (void)dismissButtonPressed:(id)sender {
    (void)sender;
    [self finishCompleted:NO];
}

- (void)dismissMovementPrompt {
    if (self.panel.isVisible && self.kind == WRRestKindMovementPrompt) {
        [self finishCompleted:NO];
    }
}

- (void)finishCompleted:(BOOL)completed {
    if (self.finishing) {
        return;
    }
    self.finishing = YES;
    [self.timer invalidate];
    self.timer = nil;
    self.endDate = nil;
    [self.panel orderOut:nil];
    self.panel.alphaValue = 1.0;
    WRRestCompletionHandler completion = self.completion;
    self.completion = nil;
    self.primaryAction = nil;
    self.secondaryAction = nil;
    if (completion) {
        completion(completed);
    }
}

- (void)dismiss {
    [self finishCompleted:NO];
}

- (void)applyAccessibilityAppearance {
    BOOL reduceTransparency = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency;
    BOOL increaseContrast = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldIncreaseContrast;
    if (reduceTransparency) {
        self.materialView.blendingMode = NSVisualEffectBlendingModeWithinWindow;
        self.materialView.material = NSVisualEffectMaterialMenu;
        self.materialView.layer.backgroundColor = WROverlayGraphite(0.99).CGColor;
    } else {
        self.materialView.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        self.materialView.material = NSVisualEffectMaterialHUDWindow;
        self.materialView.layer.backgroundColor = WROverlayGraphite(increaseContrast ? 0.90 : 0.58).CGColor;
    }
    self.materialView.layer.borderWidth = increaseContrast ? 1.0 : 0.5;
    self.materialView.layer.borderColor = WROverlayWarmWhite(increaseContrast ? 0.42 : 0.16).CGColor;
}

@end
