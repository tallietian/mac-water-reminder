#import <Cocoa/Cocoa.h>
#import <UserNotifications/UserNotifications.h>
#import "WRCore.h"
#import "WRMainViewController.h"
#import "WRReminderScheduler.h"
#import "WRRestOverlayController.h"

@interface WRAppDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, strong) WRStore *store;
@property (nonatomic, strong) WRReminderScheduler *scheduler;
@property (nonatomic, strong) NSStatusItem *statusItem;
@property (nonatomic, strong) NSPopover *popover;
@property (nonatomic, strong) WRMainViewController *mainViewController;
@property (nonatomic, strong) WRRestOverlayController *restOverlayController;
@property (nonatomic, strong) NSMenu *contextMenu;
- (void)beginMovementBreakWithDuration:(NSTimeInterval)duration;
@end

@implementation WRAppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    self.store = [[WRStore alloc] initWithUserDefaults:NSUserDefaults.standardUserDefaults];
    [self updateActivationPolicy];
    self.scheduler = [[WRReminderScheduler alloc] initWithStore:self.store];
    self.restOverlayController = [[WRRestOverlayController alloc] init];
    self.mainViewController = [[WRMainViewController alloc] initWithStore:self.store scheduler:self.scheduler];

    self.popover = [[NSPopover alloc] init];
    self.popover.behavior = NSPopoverBehaviorTransient;
    self.popover.animates = !NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    self.popover.contentSize = NSMakeSize(410, 560);
    self.popover.contentViewController = self.mainViewController;

    self.statusItem = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    self.statusItem.autosaveName = @"com.tallie.waterreminder.status";
    NSStatusBarButton *button = self.statusItem.button;
    button.target = self;
    button.action = @selector(statusItemClicked:);
    [button sendActionOn:(NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp)];
    [button setAccessibilityLabel:@"护眼、起身与饮水提醒"];

    [self buildContextMenu];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(storeChanged:)
                                               name:WRStoreDidChangeNotification object:self.store];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(openFromNotification:)
                                               name:WROpenPopoverNotification object:self.scheduler];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(showEyeRest:)
                                               name:WRShowEyeRestNotification object:self.scheduler];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(showMovementPrompt:)
                                               name:WRShowMovementPromptNotification object:self.scheduler];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(showMovementBreak:)
                                               name:WRShowMovementBreakNotification object:self.scheduler];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(dismissMovementPrompt:)
                                               name:WRDismissMovementPromptNotification object:self.scheduler];
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(accessibilityChanged:)
                                                            name:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification object:nil];
    [self updateStatusItem];
    [self.scheduler start];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    [self.restOverlayController dismiss];
    [[UNUserNotificationCenter currentNotificationCenter] removeAllPendingNotificationRequests];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return NO;
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)flag {
    (void)sender;
    (void)flag;
    [self showPopover];
    return YES;
}

- (void)buildContextMenu {
    self.contextMenu = [[NSMenu alloc] initWithTitle:@"喝水提醒"];
    NSMenuItem *open = [[NSMenuItem alloc] initWithTitle:@"打开健康提醒"
                                                  action:@selector(openFromMenu:)
                                           keyEquivalent:@""];
    open.target = self;
    [self.contextMenu addItem:open];
    [self.contextMenu addItem:NSMenuItem.separatorItem];
    NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:@"退出喝水提醒"
                                                  action:@selector(quitFromMenu:)
                                           keyEquivalent:@"q"];
    quit.target = self;
    [self.contextMenu addItem:quit];
}

- (void)statusItemClicked:(id)sender {
    NSEvent *event = NSApp.currentEvent;
    if (event.type == NSEventTypeRightMouseUp) {
        NSStatusBarButton *button = self.statusItem.button;
        if (button) {
            [self.contextMenu popUpMenuPositioningItem:nil
                                           atLocation:NSMakePoint(0, NSHeight(button.bounds) + 2)
                                               inView:button];
        }
        return;
    }
    [self togglePopover];
}

- (void)togglePopover {
    if (self.popover.isShown) {
        [self.popover performClose:nil];
    } else {
        [self showPopover];
    }
}

- (void)showPopover {
    NSStatusBarButton *button = self.statusItem.button;
    if (!button) {
        return;
    }
    [self.mainViewController refreshAnimated:NO];
    [self.popover showRelativeToRect:button.bounds ofView:button preferredEdge:NSRectEdgeMinY];
}

- (void)openFromMenu:(id)sender {
    [self showPopover];
}

- (void)openFromNotification:(NSNotification *)notification {
    [NSApp activateIgnoringOtherApps:YES];
    [self showPopover];
}

- (void)showEyeRest:(NSNotification *)notification {
    NSTimeInterval duration = [notification.userInfo[@"duration"] doubleValue];
    if (self.store.settings.soundEnabled) {
        NSBeep();
    }
    __weak typeof(self) weakSelf = self;
    [self.restOverlayController showEyeRestWithDuration:MAX(20.0, duration)
                                             completion:^(BOOL completed) {
        if (completed) {
            [weakSelf.store recordWellnessCompletionForType:WRWellnessTypeEye];
        }
    }];
}

- (void)showMovementPrompt:(NSNotification *)notification {
    NSTimeInterval duration = MAX(60.0, [notification.userInfo[@"duration"] doubleValue]);
    NSInteger snoozeMinutes = MAX(1, [notification.userInfo[@"snoozeMinutes"] integerValue]);
    NSInteger waterShortfall = MAX(0, [notification.userInfo[@"waterShortfall"] integerValue]);
    if (self.store.settings.soundEnabled) {
        NSBeep();
    }
    __weak typeof(self) weakSelf = self;
    [self.restOverlayController showMovementPromptWithBreakDuration:duration
                                                     snoozeMinutes:snoozeMinutes
                                                    waterShortfall:waterShortfall
                                                       startHandler:^{
        [weakSelf beginMovementBreakWithDuration:duration];
    } snoozeHandler:^{
        [weakSelf.scheduler snoozeMovementFromNow];
    }];
}

- (void)showMovementBreak:(NSNotification *)notification {
    NSTimeInterval duration = [notification.userInfo[@"duration"] doubleValue];
    [self beginMovementBreakWithDuration:MAX(60.0, duration)];
}

- (void)beginMovementBreakWithDuration:(NSTimeInterval)duration {
    __weak typeof(self) weakSelf = self;
    [self.restOverlayController showMovementBreakWithDuration:MAX(60.0, duration)
                                                   completion:^(BOOL completed) {
        if (completed) {
            [weakSelf.store recordWellnessCompletionForType:WRWellnessTypeMovement];
        }
    }];
}

- (void)dismissMovementPrompt:(NSNotification *)notification {
    (void)notification;
    [self.restOverlayController dismissMovementPrompt];
}

- (void)quitFromMenu:(id)sender {
    [NSApp terminate:nil];
}

- (void)storeChanged:(NSNotification *)notification {
    [self updateActivationPolicy];
    [self updateStatusItem];
}

- (void)updateActivationPolicy {
    NSApplicationActivationPolicy policy = self.store.settings.showInDock
        ? NSApplicationActivationPolicyRegular
        : NSApplicationActivationPolicyAccessory;
    if (NSApp.activationPolicy != policy) {
        [NSApp setActivationPolicy:policy];
    }
}

- (void)accessibilityChanged:(NSNotification *)notification {
    self.popover.animates = !NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
}

- (void)updateStatusItem {
    NSInteger total = self.store.todayTotal;
    NSInteger goal = MAX(1, self.store.settings.dailyGoalMl);
    CGFloat fraction = MIN(1.0, MAX(0.0, (CGFloat)total / (CGFloat)goal));
    self.statusItem.button.image = [self statusImageForFraction:fraction completed:total >= goal];
    NSDictionary *wellness = self.store.todayWellnessSummary;
    NSInteger eyeDone = [wellness[@"eyeCompleted"] integerValue];
    NSInteger eyeDue = [wellness[@"eyeDue"] integerValue];
    NSInteger movementDone = [wellness[@"movementCompleted"] integerValue];
    NSInteger movementDue = [wellness[@"movementDue"] integerValue];
    self.statusItem.button.toolTip = [NSString stringWithFormat:
        @"护眼 %ld/%ld · 起身 %ld/%ld · 饮水 %ld / %ld ml",
        (long)eyeDone, (long)eyeDue, (long)movementDone, (long)movementDue,
        (long)total, (long)goal];
    [self.statusItem.button setAccessibilityValue:[NSString stringWithFormat:
        @"今日护眼完成 %ld 次，起身活动完成 %ld 次，已喝 %ld 毫升",
        (long)eyeDone, (long)movementDone, (long)total]];
}

- (NSImage *)statusImageForFraction:(CGFloat)fraction completed:(BOOL)completed {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(20, 20) flipped:NO drawingHandler:^BOOL(NSRect dstRect) {
        (void)dstRect;
        NSRect body = NSMakeRect(5.2, 2.2, 9.6, 13.3);
        NSBezierPath *bodyPath = [NSBezierPath bezierPathWithRoundedRect:body xRadius:2.5 yRadius:2.5];
        [NSColor.blackColor setStroke];
        bodyPath.lineWidth = 1.45;
        [bodyPath stroke];

        [NSGraphicsContext saveGraphicsState];
        NSBezierPath *clip = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(body, 1.6, 1.6)
                                                            xRadius:1.4 yRadius:1.4];
        [clip addClip];
        CGFloat fillHeight = NSHeight(clip.bounds) * fraction;
        [NSColor.blackColor setFill];
        NSRectFill(NSMakeRect(NSMinX(clip.bounds), NSMinY(clip.bounds), NSWidth(clip.bounds), fillHeight));
        [NSGraphicsContext restoreGraphicsState];

        NSBezierPath *cap = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(5.0, 14.2, 10.0, 3.0)
                                                           xRadius:1.0 yRadius:1.0];
        [NSColor.blackColor setFill];
        [cap fill];
        NSBezierPath *loop = [NSBezierPath bezierPath];
        loop.lineWidth = 1.3;
        [loop moveToPoint:NSMakePoint(7.0, 17.1)];
        [loop curveToPoint:NSMakePoint(13.0, 17.1)
             controlPoint1:NSMakePoint(7.4, 19.1)
             controlPoint2:NSMakePoint(12.6, 19.1)];
        [loop stroke];

        if (completed) {
            NSBezierPath *check = [NSBezierPath bezierPath];
            check.lineWidth = 1.7;
            check.lineCapStyle = NSLineCapStyleRound;
            check.lineJoinStyle = NSLineJoinStyleRound;
            [check moveToPoint:NSMakePoint(7.0, 8.6)];
            [check lineToPoint:NSMakePoint(9.1, 6.5)];
            [check lineToPoint:NSMakePoint(13.2, 11.1)];
            [NSColor.whiteColor setStroke];
            [check stroke];
        }
        return YES;
    }];
    image.template = YES;
    return image;
}

@end
