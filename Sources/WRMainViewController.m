#import "WRMainViewController.h"
#import "WRBottleView.h"
#import "WRCore.h"
#import "WRReminderScheduler.h"
#import <ServiceManagement/ServiceManagement.h>

static NSColor *WRUICyan(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.32 green:0.84 blue:0.88 alpha:alpha];
}

static NSColor *WRUIWarmWhite(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.96 green:0.95 blue:0.91 alpha:alpha];
}

static NSColor *WRUIGraphite(CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:0.10 green:0.13 blue:0.14 alpha:alpha];
}

@interface WRFlippedView : NSView
@end
@implementation WRFlippedView
- (BOOL)isFlipped { return YES; }
@end

@interface WRMainViewController ()
@property (nonatomic, strong) WRStore *store;
@property (nonatomic, strong) WRReminderScheduler *scheduler;
@property (nonatomic, strong) NSVisualEffectView *backgroundView;
@property (nonatomic, strong) NSSegmentedControl *segmentControl;
@property (nonatomic, strong) NSView *todayPage;
@property (nonatomic, strong) NSView *historyPage;
@property (nonatomic, strong) NSView *settingsPage;

@property (nonatomic, strong) NSTextField *totalLabel;
@property (nonatomic, strong) NSTextField *goalLabel;
@property (nonatomic, strong) NSTextField *statusLabel;
@property (nonatomic, strong) NSTextField *nextLabel;
@property (nonatomic, strong) NSTextField *wellnessLabel;
@property (nonatomic, strong) WRBottlePairView *bottlePair;
@property (nonatomic, strong) NSButton *undoButton;

@property (nonatomic, strong) WRHistoryView *historyView;
@property (nonatomic, strong) NSTextField *historySummaryLabel;

@property (nonatomic, strong) NSTextField *goalField;
@property (nonatomic, strong) NSTextField *capacityField;
@property (nonatomic, strong) NSTextField *markField;
@property (nonatomic, strong) NSDatePicker *startPicker;
@property (nonatomic, strong) NSDatePicker *lunchStartPicker;
@property (nonatomic, strong) NSDatePicker *afternoonStartPicker;
@property (nonatomic, strong) NSDatePicker *endPicker;
@property (nonatomic, strong) NSTextField *intervalField;
@property (nonatomic, strong) NSTextField *snoozeField;
@property (nonatomic, strong) NSTextField *eyeIntervalField;
@property (nonatomic, strong) NSTextField *eyeBreakField;
@property (nonatomic, strong) NSTextField *movementIntervalField;
@property (nonatomic, strong) NSTextField *movementBreakField;
@property (nonatomic, strong) NSTextField *movementSnoozeField;
@property (nonatomic, strong) NSButton *eyeCheck;
@property (nonatomic, strong) NSButton *movementCheck;
@property (nonatomic, strong) NSButton *soundCheck;
@property (nonatomic, strong) NSButton *dockCheck;
@property (nonatomic, strong) NSButton *loginCheck;
@property (nonatomic, strong) NSTextField *settingsMessageLabel;
@property (nonatomic, strong) NSTextField *notificationStatusLabel;
@property (nonatomic, strong) NSButton *notificationSettingsButton;
@end

@implementation WRMainViewController

- (instancetype)initWithStore:(WRStore *)store scheduler:(WRReminderScheduler *)scheduler {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _store = store;
        _scheduler = scheduler;
        self.preferredContentSize = NSMakeSize(410, 560);
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(storeChanged:)
                                                   name:WRStoreDidChangeNotification object:store];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(settingsChanged:)
                                                   name:WRSettingsDidChangeNotification object:store];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(notificationStatusChanged:)
                                                   name:WRNotificationStatusDidChangeNotification object:scheduler];
        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(accessibilityOptionsChanged:)
                                                                name:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification
                                                              object:nil];
    }
    return self;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}

- (void)loadView {
    self.backgroundView = [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, 0, 410, 560)];
    self.backgroundView.material = NSVisualEffectMaterialHUDWindow;
    self.backgroundView.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    self.backgroundView.state = NSVisualEffectStateActive;
    self.backgroundView.wantsLayer = YES;
    self.backgroundView.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    self.view = self.backgroundView;
    [self buildInterface];
    [self applyAccessibilityAppearance];
    [self refreshSettingsControls];
    [self refreshAnimated:NO];
    [self updateNotificationStatus];
}

- (void)viewWillAppear {
    [super viewWillAppear];
    [self.scheduler refreshAuthorizationStatus];
    [self refreshAnimated:NO];
}

- (void)buildInterface {
    NSTextField *title = [NSTextField labelWithString:@"喝水提醒"];
    title.font = [NSFont systemFontOfSize:19 weight:NSFontWeightSemibold];
    title.textColor = WRUIWarmWhite(0.96);
    title.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *subtitle = [NSTextField labelWithString:@"护眼 · 起身优先 · 饮水记录"];
    subtitle.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
    subtitle.textColor = WRUIWarmWhite(0.52);
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;

    NSStackView *titleStack = [NSStackView stackViewWithViews:@[title, subtitle]];
    titleStack.orientation = NSUserInterfaceLayoutOrientationVertical;
    titleStack.spacing = 2;
    titleStack.alignment = NSLayoutAttributeLeading;
    titleStack.translatesAutoresizingMaskIntoConstraints = NO;

    self.segmentControl = [NSSegmentedControl segmentedControlWithLabels:@[@"今天", @"近 7 天", @"设置"]
                                                              trackingMode:NSSegmentSwitchTrackingSelectOne
                                                                    target:self
                                                                    action:@selector(segmentChanged:)];
    self.segmentControl.selectedSegment = 0;
    self.segmentControl.controlSize = NSControlSizeSmall;
    self.segmentControl.translatesAutoresizingMaskIntoConstraints = NO;

    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    self.todayPage = [self buildTodayPage];
    self.historyPage = [self buildHistoryPage];
    self.settingsPage = [self buildSettingsPage];
    for (NSView *page in @[self.todayPage, self.historyPage, self.settingsPage]) {
        page.translatesAutoresizingMaskIntoConstraints = NO;
        [content addSubview:page];
        [NSLayoutConstraint activateConstraints:@[
            [page.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
            [page.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
            [page.topAnchor constraintEqualToAnchor:content.topAnchor],
            [page.bottomAnchor constraintEqualToAnchor:content.bottomAnchor],
        ]];
    }
    self.historyPage.hidden = YES;
    self.settingsPage.hidden = YES;

    [self.view addSubview:titleStack];
    [self.view addSubview:self.segmentControl];
    [self.view addSubview:content];
    [NSLayoutConstraint activateConstraints:@[
        [titleStack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [titleStack.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:16],
        [self.segmentControl.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-18],
        [self.segmentControl.centerYAnchor constraintEqualToAnchor:titleStack.centerYAnchor],
        [self.segmentControl.widthAnchor constraintEqualToConstant:180],
        [content.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:18],
        [content.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-18],
        [content.topAnchor constraintEqualToAnchor:titleStack.bottomAnchor constant:13],
        [content.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-16],
    ]];
}

- (NSView *)buildTodayPage {
    NSView *page = [[NSView alloc] initWithFrame:NSZeroRect];

    self.totalLabel = [NSTextField labelWithString:@"0 ml"];
    self.totalLabel.font = [NSFont monospacedDigitSystemFontOfSize:28 weight:NSFontWeightBold];
    self.totalLabel.textColor = WRUIWarmWhite(0.98);
    self.totalLabel.alignment = NSTextAlignmentCenter;

    self.goalLabel = [NSTextField labelWithString:@"今日目标 2000 ml"];
    self.goalLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.goalLabel.textColor = WRUIWarmWhite(0.54);
    self.goalLabel.alignment = NSTextAlignmentCenter;

    self.statusLabel = [NSTextField labelWithString:@"准备开始"];
    self.statusLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    self.statusLabel.alignment = NSTextAlignmentCenter;
    self.statusLabel.textColor = WRUICyan(0.96);

    self.nextLabel = [NSTextField labelWithString:@"下次检查 08:30"];
    self.nextLabel.font = [NSFont systemFontOfSize:11 weight:NSFontWeightSemibold];
    self.nextLabel.alignment = NSTextAlignmentCenter;
    self.nextLabel.textColor = WRUIWarmWhite(0.68);

    self.wellnessLabel = [NSTextField labelWithString:@"护眼 0/0 · 起身 0/0"];
    self.wellnessLabel.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightSemibold];
    self.wellnessLabel.alignment = NSTextAlignmentCenter;
    self.wellnessLabel.textColor = WRUICyan(0.96);

    NSStackView *summary = [NSStackView stackViewWithViews:
        @[self.wellnessLabel, self.nextLabel, self.totalLabel, self.goalLabel, self.statusLabel]];
    summary.orientation = NSUserInterfaceLayoutOrientationVertical;
    summary.spacing = 3;
    summary.alignment = NSLayoutAttributeCenterX;
    summary.translatesAutoresizingMaskIntoConstraints = NO;

    self.bottlePair = [[WRBottlePairView alloc] initWithFrame:NSZeroRect];
    self.bottlePair.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *recordLabel = [NSTextField labelWithString:@"记录本次饮水"];
    recordLabel.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    recordLabel.textColor = WRUIWarmWhite(0.52);
    recordLabel.alignment = NSTextAlignmentCenter;
    recordLabel.translatesAutoresizingMaskIntoConstraints = NO;

    NSMutableArray<NSStackView *> *buttonRows = [NSMutableArray arrayWithCapacity:2];
    for (NSArray<NSNumber *> *amountRow in @[@[@50, @100, @250], @[@500, @850, @1000]]) {
        NSMutableArray<NSButton *> *buttons = [NSMutableArray arrayWithCapacity:3];
        for (NSNumber *amount in amountRow) {
            NSButton *button = [NSButton buttonWithTitle:[NSString stringWithFormat:@"+%@", amount]
                                                 target:self action:@selector(addWater:)];
            button.tag = amount.integerValue;
            button.bezelStyle = NSBezelStyleRounded;
            button.controlSize = NSControlSizeLarge;
            button.font = [NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightSemibold];
            button.contentTintColor = WRUIWarmWhite(0.96);
            button.toolTip = [NSString stringWithFormat:@"记录 %@ 毫升", amount];
            button.translatesAutoresizingMaskIntoConstraints = NO;
            [buttons addObject:button];
        }
        NSStackView *row = [NSStackView stackViewWithViews:buttons];
        row.orientation = NSUserInterfaceLayoutOrientationHorizontal;
        row.spacing = 7;
        row.distribution = NSStackViewDistributionFillEqually;
        [buttonRows addObject:row];
    }
    NSStackView *buttonGrid = [NSStackView stackViewWithViews:buttonRows];
    buttonGrid.orientation = NSUserInterfaceLayoutOrientationVertical;
    buttonGrid.spacing = 6;
    buttonGrid.distribution = NSStackViewDistributionFillEqually;
    buttonGrid.translatesAutoresizingMaskIntoConstraints = NO;

    self.undoButton = [NSButton buttonWithTitle:@"撤销上次记录" target:self action:@selector(undoLast:)];
    self.undoButton.bezelStyle = NSBezelStyleInline;
    self.undoButton.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    self.undoButton.contentTintColor = WRUIWarmWhite(0.62);
    self.undoButton.translatesAutoresizingMaskIntoConstraints = NO;

    [page addSubview:summary];
    [page addSubview:self.bottlePair];
    [page addSubview:recordLabel];
    [page addSubview:buttonGrid];
    [page addSubview:self.undoButton];
    [NSLayoutConstraint activateConstraints:@[
        [summary.topAnchor constraintEqualToAnchor:page.topAnchor constant:2],
        [summary.centerXAnchor constraintEqualToAnchor:page.centerXAnchor],
        [self.bottlePair.topAnchor constraintEqualToAnchor:summary.bottomAnchor constant:4],
        [self.bottlePair.leadingAnchor constraintEqualToAnchor:page.leadingAnchor],
        [self.bottlePair.trailingAnchor constraintEqualToAnchor:page.trailingAnchor],
        [self.bottlePair.heightAnchor constraintEqualToConstant:240],
        [recordLabel.topAnchor constraintEqualToAnchor:self.bottlePair.bottomAnchor constant:5],
        [recordLabel.centerXAnchor constraintEqualToAnchor:page.centerXAnchor],
        [buttonGrid.topAnchor constraintEqualToAnchor:recordLabel.bottomAnchor constant:6],
        [buttonGrid.leadingAnchor constraintEqualToAnchor:page.leadingAnchor],
        [buttonGrid.trailingAnchor constraintEqualToAnchor:page.trailingAnchor],
        [buttonGrid.heightAnchor constraintEqualToConstant:76],
        [self.undoButton.topAnchor constraintEqualToAnchor:buttonGrid.bottomAnchor constant:5],
        [self.undoButton.centerXAnchor constraintEqualToAnchor:page.centerXAnchor],
        [self.undoButton.bottomAnchor constraintLessThanOrEqualToAnchor:page.bottomAnchor],
    ]];
    return page;
}

- (NSView *)buildHistoryPage {
    NSView *page = [[NSView alloc] initWithFrame:NSZeroRect];
    NSTextField *heading = [NSTextField labelWithString:@"最近 7 天"];
    heading.font = [NSFont systemFontOfSize:22 weight:NSFontWeightSemibold];
    heading.textColor = WRUIWarmWhite(0.96);
    heading.translatesAutoresizingMaskIntoConstraints = NO;

    self.historySummaryLabel = [NSTextField wrappingLabelWithString:@"饮水达标 0/7 · 护眼 0/0 · 起身 0/0"];
    self.historySummaryLabel.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.historySummaryLabel.textColor = WRUIWarmWhite(0.55);
    self.historySummaryLabel.maximumNumberOfLines = 2;
    self.historySummaryLabel.translatesAutoresizingMaskIntoConstraints = NO;

    NSTextField *explanation = [NSTextField wrappingLabelWithString:
        @"水杯柱代表饮水；杯下青色短线为护眼、暖色短线为起身完成率。数据只保留最近七天。"];
    explanation.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
    explanation.textColor = WRUIWarmWhite(0.48);
    explanation.maximumNumberOfLines = 2;
    explanation.translatesAutoresizingMaskIntoConstraints = NO;

    self.historyView = [[WRHistoryView alloc] initWithFrame:NSZeroRect];
    self.historyView.translatesAutoresizingMaskIntoConstraints = NO;

    NSBox *privacyBox = [[NSBox alloc] initWithFrame:NSZeroRect];
    privacyBox.boxType = NSBoxCustom;
    privacyBox.cornerRadius = 12;
    privacyBox.fillColor = WRUIGraphite(0.42);
    privacyBox.borderColor = WRUIWarmWhite(0.10);
    privacyBox.titlePosition = NSNoTitle;
    privacyBox.translatesAutoresizingMaskIntoConstraints = NO;
    NSTextField *privacy = [NSTextField wrappingLabelWithString:@"饮水与休息记录只保存在这台 Mac，本工具没有联网功能。"];
    privacy.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    privacy.textColor = WRUIWarmWhite(0.64);
    privacy.alignment = NSTextAlignmentCenter;
    privacy.translatesAutoresizingMaskIntoConstraints = NO;
    [privacyBox addSubview:privacy];

    [page addSubview:heading];
    [page addSubview:self.historySummaryLabel];
    [page addSubview:explanation];
    [page addSubview:self.historyView];
    [page addSubview:privacyBox];
    [NSLayoutConstraint activateConstraints:@[
        [heading.topAnchor constraintEqualToAnchor:page.topAnchor constant:12],
        [heading.leadingAnchor constraintEqualToAnchor:page.leadingAnchor constant:8],
        [self.historySummaryLabel.topAnchor constraintEqualToAnchor:heading.bottomAnchor constant:4],
        [self.historySummaryLabel.leadingAnchor constraintEqualToAnchor:heading.leadingAnchor],
        [self.historySummaryLabel.trailingAnchor constraintLessThanOrEqualToAnchor:page.trailingAnchor constant:-8],
        [explanation.topAnchor constraintEqualToAnchor:self.historySummaryLabel.bottomAnchor constant:14],
        [explanation.leadingAnchor constraintEqualToAnchor:heading.leadingAnchor],
        [explanation.trailingAnchor constraintEqualToAnchor:page.trailingAnchor constant:-8],
        [self.historyView.topAnchor constraintEqualToAnchor:explanation.bottomAnchor constant:12],
        [self.historyView.leadingAnchor constraintEqualToAnchor:page.leadingAnchor],
        [self.historyView.trailingAnchor constraintEqualToAnchor:page.trailingAnchor],
        [self.historyView.heightAnchor constraintEqualToConstant:250],
        [privacyBox.topAnchor constraintEqualToAnchor:self.historyView.bottomAnchor constant:18],
        [privacyBox.leadingAnchor constraintEqualToAnchor:page.leadingAnchor constant:8],
        [privacyBox.trailingAnchor constraintEqualToAnchor:page.trailingAnchor constant:-8],
        [privacyBox.heightAnchor constraintEqualToConstant:48],
        [privacy.centerXAnchor constraintEqualToAnchor:privacyBox.centerXAnchor],
        [privacy.centerYAnchor constraintEqualToAnchor:privacyBox.centerYAnchor],
        [privacy.leadingAnchor constraintGreaterThanOrEqualToAnchor:privacyBox.leadingAnchor constant:12],
        [privacy.trailingAnchor constraintLessThanOrEqualToAnchor:privacyBox.trailingAnchor constant:-12],
    ]];
    return page;
}

- (NSView *)buildSettingsPage {
    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSZeroRect];
    scroll.drawsBackground = NO;
    scroll.hasVerticalScroller = YES;
    scroll.autohidesScrollers = YES;
    scroll.borderType = NSNoBorder;

    WRFlippedView *document = [[WRFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 365, 1020)];
    document.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.documentView = document;

    NSStackView *stack = [[NSStackView alloc] initWithFrame:NSZeroRect];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 9;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [document addSubview:stack];

    [stack addArrangedSubview:[self sectionLabel:@"饮水目标"]];
    self.goalField = [self numberField];
    self.capacityField = [self numberField];
    self.markField = [self numberField];
    [stack addArrangedSubview:[self formRowWithTitle:@"每日目标" control:self.goalField unit:@"ml"]];
    [stack addArrangedSubview:[self formRowWithTitle:@"水杯容量" control:self.capacityField unit:@"ml"]];
    [stack addArrangedSubview:[self formRowWithTitle:@"标记刻度" control:self.markField unit:@"ml"]];

    [stack addArrangedSubview:[self spacerWithHeight:4]];
    [stack addArrangedSubview:[self sectionLabel:@"工作时段"]];
    self.startPicker = [self timePicker];
    self.lunchStartPicker = [self timePicker];
    self.afternoonStartPicker = [self timePicker];
    self.endPicker = [self timePicker];
    [stack addArrangedSubview:[self formRowWithTitle:@"上午开始" control:self.startPicker unit:@""]];
    [stack addArrangedSubview:[self formRowWithTitle:@"午休开始" control:self.lunchStartPicker unit:@""]];
    [stack addArrangedSubview:[self formRowWithTitle:@"下午开始" control:self.afternoonStartPicker unit:@""]];
    [stack addArrangedSubview:[self formRowWithTitle:@"下班时间" control:self.endPicker unit:@""]];

    [stack addArrangedSubview:[self spacerWithHeight:4]];
    [stack addArrangedSubview:[self sectionLabel:@"护眼与起身（优先）"]];
    self.eyeCheck = [NSButton checkboxWithTitle:@"启用重点护眼提醒" target:nil action:nil];
    self.eyeCheck.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.eyeCheck.contentTintColor = WRUIWarmWhite(0.86);
    [stack addArrangedSubview:self.eyeCheck];
    self.eyeIntervalField = [self numberField];
    self.eyeBreakField = [self numberField];
    [stack addArrangedSubview:[self formRowWithTitle:@"护眼间隔" control:self.eyeIntervalField unit:@"分钟"]];
    [stack addArrangedSubview:[self formRowWithTitle:@"护眼时长" control:self.eyeBreakField unit:@"秒"]];

    self.movementCheck = [NSButton checkboxWithTitle:@"启用重点起身提醒" target:nil action:nil];
    self.movementCheck.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.movementCheck.contentTintColor = WRUIWarmWhite(0.86);
    [stack addArrangedSubview:self.movementCheck];
    self.movementIntervalField = [self numberField];
    self.movementBreakField = [self numberField];
    self.movementSnoozeField = [self numberField];
    [stack addArrangedSubview:[self formRowWithTitle:@"久坐间隔" control:self.movementIntervalField unit:@"分钟"]];
    [stack addArrangedSubview:[self formRowWithTitle:@"活动时长" control:self.movementBreakField unit:@"分钟"]];
    [stack addArrangedSubview:[self formRowWithTitle:@"久坐稍后提醒" control:self.movementSnoozeField unit:@"分钟"]];

    self.soundCheck = [NSButton checkboxWithTitle:@"护眼、起身和饮水提醒使用提示音" target:nil action:nil];
    self.soundCheck.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    self.soundCheck.contentTintColor = WRUICyan(0.90);
    [stack addArrangedSubview:self.soundCheck];

    [stack addArrangedSubview:[self spacerWithHeight:4]];
    [stack addArrangedSubview:[self sectionLabel:@"饮水提醒"]];
    self.intervalField = [self numberField];
    self.snoozeField = [self numberField];
    [stack addArrangedSubview:[self formRowWithTitle:@"检查间隔" control:self.intervalField unit:@"分钟"]];
    [stack addArrangedSubview:[self formRowWithTitle:@"稍后提醒" control:self.snoozeField unit:@"分钟"]];

    [stack addArrangedSubview:[self spacerWithHeight:4]];
    [stack addArrangedSubview:[self sectionLabel:@"系统"]];
    self.dockCheck = [NSButton checkboxWithTitle:@"在程序坞中显示图标（方便重新打开和退出）" target:nil action:nil];
    self.dockCheck.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.dockCheck.contentTintColor = WRUIWarmWhite(0.86);
    [stack addArrangedSubview:self.dockCheck];
    self.loginCheck = [NSButton checkboxWithTitle:@"登录 Mac 后自动启动" target:nil action:nil];
    self.loginCheck.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    self.loginCheck.contentTintColor = WRUIWarmWhite(0.86);
    [stack addArrangedSubview:self.loginCheck];

    NSButton *saveButton = [NSButton buttonWithTitle:@"保存并应用" target:self action:@selector(saveSettings:)];
    saveButton.bezelStyle = NSBezelStyleRounded;
    saveButton.controlSize = NSControlSizeLarge;
    saveButton.font = [NSFont systemFontOfSize:12 weight:NSFontWeightSemibold];
    saveButton.translatesAutoresizingMaskIntoConstraints = NO;
    [saveButton.widthAnchor constraintEqualToConstant:118].active = YES;
    [stack addArrangedSubview:saveButton];

    self.settingsMessageLabel = [NSTextField wrappingLabelWithString:@""];
    self.settingsMessageLabel.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    self.settingsMessageLabel.textColor = WRUICyan(0.92);
    self.settingsMessageLabel.maximumNumberOfLines = 2;
    [stack addArrangedSubview:self.settingsMessageLabel];

    [stack addArrangedSubview:[self spacerWithHeight:5]];
    [stack addArrangedSubview:[self sectionLabel:@"通知权限"]];
    self.notificationStatusLabel = [NSTextField wrappingLabelWithString:@"正在检查通知权限…"];
    self.notificationStatusLabel.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    self.notificationStatusLabel.textColor = WRUIWarmWhite(0.62);
    self.notificationStatusLabel.maximumNumberOfLines = 2;
    [stack addArrangedSubview:self.notificationStatusLabel];
    self.notificationSettingsButton = [NSButton buttonWithTitle:@"打开系统通知设置"
                                                         target:self action:@selector(openNotificationSettings:)];
    self.notificationSettingsButton.bezelStyle = NSBezelStyleInline;
    self.notificationSettingsButton.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    self.notificationSettingsButton.contentTintColor = WRUICyan(0.95);
    [stack addArrangedSubview:self.notificationSettingsButton];

    [stack addArrangedSubview:[self spacerWithHeight:8]];
    NSButton *quitButton = [NSButton buttonWithTitle:@"退出喝水提醒" target:self action:@selector(quitApplication:)];
    quitButton.bezelStyle = NSBezelStyleInline;
    quitButton.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    quitButton.contentTintColor = [NSColor colorWithCalibratedRed:1 green:0.56 blue:0.48 alpha:0.86];
    [stack addArrangedSubview:quitButton];

    [NSLayoutConstraint activateConstraints:@[
        [document.widthAnchor constraintEqualToAnchor:scroll.contentView.widthAnchor],
        [document.heightAnchor constraintGreaterThanOrEqualToConstant:1020],
        [stack.topAnchor constraintEqualToAnchor:document.topAnchor constant:10],
        [stack.leadingAnchor constraintEqualToAnchor:document.leadingAnchor constant:8],
        [stack.trailingAnchor constraintEqualToAnchor:document.trailingAnchor constant:-14],
        [stack.bottomAnchor constraintLessThanOrEqualToAnchor:document.bottomAnchor constant:-12],
    ]];
    return scroll;
}

- (NSTextField *)sectionLabel:(NSString *)text {
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    label.textColor = WRUIWarmWhite(0.92);
    return label;
}

- (NSTextField *)numberField {
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 90, 24)];
    field.alignment = NSTextAlignmentRight;
    field.font = [NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightMedium];
    field.formatter = [[NSNumberFormatter alloc] init];
    field.translatesAutoresizingMaskIntoConstraints = NO;
    [field.widthAnchor constraintEqualToConstant:92].active = YES;
    return field;
}

- (NSDatePicker *)timePicker {
    NSDatePicker *picker = [[NSDatePicker alloc] initWithFrame:NSMakeRect(0, 0, 110, 24)];
    picker.datePickerStyle = NSDatePickerStyleTextFieldAndStepper;
    picker.datePickerElements = NSDatePickerElementFlagHourMinute;
    picker.translatesAutoresizingMaskIntoConstraints = NO;
    [picker.widthAnchor constraintEqualToConstant:108].active = YES;
    return picker;
}

- (NSView *)formRowWithTitle:(NSString *)title control:(NSView *)control unit:(NSString *)unit {
    NSView *row = [[NSView alloc] initWithFrame:NSZeroRect];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    NSTextField *label = [NSTextField labelWithString:title];
    label.font = [NSFont systemFontOfSize:12 weight:NSFontWeightMedium];
    label.textColor = WRUIWarmWhite(0.68);
    label.translatesAutoresizingMaskIntoConstraints = NO;
    control.translatesAutoresizingMaskIntoConstraints = NO;
    NSTextField *unitLabel = [NSTextField labelWithString:unit];
    unitLabel.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
    unitLabel.textColor = WRUIWarmWhite(0.45);
    unitLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [row addSubview:label];
    [row addSubview:control];
    [row addSubview:unitLabel];
    [NSLayoutConstraint activateConstraints:@[
        [row.heightAnchor constraintEqualToConstant:27],
        [row.widthAnchor constraintEqualToConstant:332],
        [label.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [label.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [control.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:118],
        [control.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [unitLabel.leadingAnchor constraintEqualToAnchor:control.trailingAnchor constant:7],
        [unitLabel.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
    ]];
    return row;
}

- (NSView *)spacerWithHeight:(CGFloat)height {
    NSView *spacer = [[NSView alloc] initWithFrame:NSZeroRect];
    [spacer.heightAnchor constraintEqualToConstant:height].active = YES;
    return spacer;
}

- (void)segmentChanged:(NSSegmentedControl *)sender {
    self.todayPage.hidden = sender.selectedSegment != 0;
    self.historyPage.hidden = sender.selectedSegment != 1;
    self.settingsPage.hidden = sender.selectedSegment != 2;
    if (sender.selectedSegment == 1) {
        [self refreshHistory];
    } else if (sender.selectedSegment == 2) {
        [self refreshSettingsControls];
        [self updateNotificationStatus];
    }
}

- (void)addWater:(NSButton *)sender {
    [self.store addAmount:sender.tag];
    [self refreshAnimated:YES];
}

- (void)undoLast:(id)sender {
    if ([self.store undoLastEntry]) {
        [self refreshAnimated:YES];
    }
}

- (void)saveSettings:(id)sender {
    WRSettings *settings = [self.store.settings copy];
    settings.dailyGoalMl = self.goalField.integerValue;
    settings.cupCapacityMl = self.capacityField.integerValue;
    settings.markMl = self.markField.integerValue;
    NSDateComponents *start = [self.store.calendar components:(NSCalendarUnitHour | NSCalendarUnitMinute)
                                                    fromDate:self.startPicker.dateValue];
    NSDateComponents *lunchStart = [self.store.calendar components:(NSCalendarUnitHour | NSCalendarUnitMinute)
                                                          fromDate:self.lunchStartPicker.dateValue];
    NSDateComponents *afternoonStart = [self.store.calendar components:(NSCalendarUnitHour | NSCalendarUnitMinute)
                                                              fromDate:self.afternoonStartPicker.dateValue];
    NSDateComponents *end = [self.store.calendar components:(NSCalendarUnitHour | NSCalendarUnitMinute)
                                                  fromDate:self.endPicker.dateValue];
    settings.activeStartMinute = start.hour * 60 + start.minute;
    settings.lunchStartMinute = lunchStart.hour * 60 + lunchStart.minute;
    settings.afternoonStartMinute = afternoonStart.hour * 60 + afternoonStart.minute;
    settings.activeEndMinute = end.hour * 60 + end.minute;
    settings.intervalMinutes = self.intervalField.integerValue;
    settings.snoozeMinutes = self.snoozeField.integerValue;
    settings.eyeIntervalMinutes = self.eyeIntervalField.integerValue;
    settings.eyeBreakSeconds = self.eyeBreakField.integerValue;
    settings.movementIntervalMinutes = self.movementIntervalField.integerValue;
    settings.movementBreakMinutes = self.movementBreakField.integerValue;
    settings.movementSnoozeMinutes = self.movementSnoozeField.integerValue;
    settings.eyeRemindersEnabled = self.eyeCheck.state == NSControlStateValueOn;
    settings.movementRemindersEnabled = self.movementCheck.state == NSControlStateValueOn;
    settings.soundEnabled = self.soundCheck.state == NSControlStateValueOn;
    settings.showInDock = self.dockCheck.state == NSControlStateValueOn;
    BOOL requestedLogin = self.loginCheck.state == NSControlStateValueOn;

    NSString *validationMessage = nil;
    if (![settings validateWithMessage:&validationMessage]) {
        self.settingsMessageLabel.textColor = [NSColor colorWithCalibratedRed:1 green:0.56 blue:0.48 alpha:0.95];
        self.settingsMessageLabel.stringValue = validationMessage ?: @"设置内容有误。";
        return;
    }

    NSString *loginMessage = [self updateLaunchAtLogin:requestedLogin];
    settings.launchAtLogin = self.loginCheck.state == NSControlStateValueOn;
    [self.store saveSettings:settings];
    self.settingsMessageLabel.textColor = WRUICyan(0.92);
    self.settingsMessageLabel.stringValue = loginMessage.length > 0 ? loginMessage : @"已保存并应用。";
    [self refreshAnimated:NO];
}

- (NSString *)updateLaunchAtLogin:(BOOL)shouldEnable {
    if (@available(macOS 13.0, *)) {
        SMAppService *service = SMAppService.mainAppService;
        BOOL alreadyEnabled = service.status == SMAppServiceStatusEnabled ||
            service.status == SMAppServiceStatusRequiresApproval;
        if (alreadyEnabled == shouldEnable) {
            return service.status == SMAppServiceStatusRequiresApproval ? @"已保存；登录启动仍需在系统设置中批准。" : @"";
        }
        NSError *error = nil;
        BOOL success = shouldEnable ? [service registerAndReturnError:&error] : [service unregisterAndReturnError:&error];
        if (!success) {
            self.loginCheck.state = alreadyEnabled ? NSControlStateValueOn : NSControlStateValueOff;
            return [NSString stringWithFormat:@"其他设置已保存；登录启动未更改：%@", error.localizedDescription ?: @"系统拒绝了操作"];
        }
        if (service.status == SMAppServiceStatusRequiresApproval) {
            return @"已保存；请在“登录项”设置中批准自动启动。";
        }
    }
    return @"";
}

- (void)openNotificationSettings:(id)sender {
    [self.scheduler openSystemNotificationSettings];
}

- (void)quitApplication:(id)sender {
    [NSApp terminate:nil];
}

- (void)refreshAnimated:(BOOL)animated {
    if (!self.isViewLoaded) {
        return;
    }
    NSInteger total = self.store.todayTotal;
    WRSettings *settings = self.store.settings;
    self.totalLabel.stringValue = [NSString stringWithFormat:@"%ld ml", (long)total];
    self.goalLabel.stringValue = [NSString stringWithFormat:@"今日目标 %ld ml", (long)settings.dailyGoalMl];
    self.nextLabel.stringValue = [NSString stringWithFormat:@"重点提醒 · %@", [self.scheduler nextReminderDescription]];
    NSDictionary *wellness = self.store.todayWellnessSummary;
    self.wellnessLabel.stringValue = [NSString stringWithFormat:@"今日护眼 %ld/%ld · 起身 %ld/%ld",
        (long)[wellness[@"eyeCompleted"] integerValue], (long)[wellness[@"eyeDue"] integerValue],
        (long)[wellness[@"movementCompleted"] integerValue], (long)[wellness[@"movementDue"] integerValue]];
    self.undoButton.enabled = self.store.todayEntries.count > 0;
    [self.bottlePair updateTotal:total goal:settings.dailyGoalMl cupCapacity:settings.cupCapacityMl
                            mark:settings.markMl animated:animated];
    [self updateStatusForTotal:total];
    [self refreshHistory];
}

- (void)updateStatusForTotal:(NSInteger)total {
    WRSettings *settings = self.store.settings;
    NSDate *now = [NSDate date];
    NSDate *start = WRDateAtMinuteOfDay(now, settings.activeStartMinute, self.store.calendar);
    NSDate *lunchStart = WRDateAtMinuteOfDay(now, settings.lunchStartMinute, self.store.calendar);
    NSDate *afternoonStart = WRDateAtMinuteOfDay(now, settings.afternoonStartMinute, self.store.calendar);
    NSDate *end = WRDateAtMinuteOfDay(now, settings.activeEndMinute, self.store.calendar);
    if (total >= settings.dailyGoalMl) {
        self.statusLabel.stringValue = total > settings.dailyGoalMl ?
            [NSString stringWithFormat:@"今日完成 · 超出 %ld ml", (long)(total - settings.dailyGoalMl)] : @"今日已完成";
        self.statusLabel.textColor = WRUICyan(0.98);
        return;
    }
    if ([now compare:start] == NSOrderedAscending) {
        self.statusLabel.stringValue = [NSString stringWithFormat:@"%02ld:%02ld 开始提醒",
                                        (long)(settings.activeStartMinute / 60), (long)(settings.activeStartMinute % 60)];
        self.statusLabel.textColor = WRUIWarmWhite(0.68);
        return;
    }
    if ([now compare:end] != NSOrderedAscending) {
        self.statusLabel.stringValue = [NSString stringWithFormat:@"今天还差 %ld ml",
                                        (long)(settings.dailyGoalMl - total)];
        self.statusLabel.textColor = [NSColor colorWithCalibratedRed:1 green:0.68 blue:0.40 alpha:0.95];
        return;
    }
    if ([now compare:lunchStart] != NSOrderedAscending && [now compare:afternoonStart] == NSOrderedAscending) {
        self.statusLabel.stringValue = [NSString stringWithFormat:@"午休中 · %02ld:%02ld 继续",
                                        (long)(settings.afternoonStartMinute / 60),
                                        (long)(settings.afternoonStartMinute % 60)];
        self.statusLabel.textColor = WRUIWarmWhite(0.68);
        return;
    }
    NSInteger expected = WRExpectedAmountAtDate(now, settings, self.store.calendar);
    if (total < expected) {
        self.statusLabel.stringValue = [NSString stringWithFormat:@"当前进度落后 %ld ml", (long)(expected - total)];
        self.statusLabel.textColor = [NSColor colorWithCalibratedRed:1 green:0.68 blue:0.40 alpha:0.95];
    } else {
        self.statusLabel.stringValue = @"进度正常";
        self.statusLabel.textColor = WRUICyan(0.96);
    }
}

- (void)refreshHistory {
    if (!self.historyView) {
        return;
    }
    NSArray<NSDictionary *> *totals = self.store.lastSevenDayTotals;
    NSInteger completed = 0;
    NSInteger eyeDue = 0;
    NSInteger eyeCompleted = 0;
    NSInteger movementDue = 0;
    NSInteger movementCompleted = 0;
    for (NSDictionary *day in totals) {
        if ([day[@"totalMl"] integerValue] >= self.store.settings.dailyGoalMl) {
            completed++;
        }
        eyeDue += [day[@"eyeDue"] integerValue];
        eyeCompleted += [day[@"eyeCompleted"] integerValue];
        movementDue += [day[@"movementDue"] integerValue];
        movementCompleted += [day[@"movementCompleted"] integerValue];
    }
    self.historySummaryLabel.stringValue = [NSString stringWithFormat:
        @"饮水达标 %ld/7 · 护眼 %ld/%ld · 起身 %ld/%ld",
        (long)completed, (long)eyeCompleted, (long)eyeDue,
        (long)movementCompleted, (long)movementDue];
    [self.historyView updateDayTotals:totals goal:self.store.settings.dailyGoalMl];
}

- (void)refreshSettingsControls {
    if (!self.goalField) {
        return;
    }
    WRSettings *settings = self.store.settings;
    self.goalField.integerValue = settings.dailyGoalMl;
    self.capacityField.integerValue = settings.cupCapacityMl;
    self.markField.integerValue = settings.markMl;
    self.intervalField.integerValue = settings.intervalMinutes;
    self.snoozeField.integerValue = settings.snoozeMinutes;
    self.eyeIntervalField.integerValue = settings.eyeIntervalMinutes;
    self.eyeBreakField.integerValue = settings.eyeBreakSeconds;
    self.movementIntervalField.integerValue = settings.movementIntervalMinutes;
    self.movementBreakField.integerValue = settings.movementBreakMinutes;
    self.movementSnoozeField.integerValue = settings.movementSnoozeMinutes;
    self.eyeCheck.state = settings.eyeRemindersEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.movementCheck.state = settings.movementRemindersEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.soundCheck.state = settings.soundEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.dockCheck.state = settings.showInDock ? NSControlStateValueOn : NSControlStateValueOff;
    self.startPicker.dateValue = WRDateAtMinuteOfDay([NSDate date], settings.activeStartMinute, self.store.calendar);
    self.lunchStartPicker.dateValue = WRDateAtMinuteOfDay([NSDate date], settings.lunchStartMinute, self.store.calendar);
    self.afternoonStartPicker.dateValue = WRDateAtMinuteOfDay([NSDate date], settings.afternoonStartMinute, self.store.calendar);
    self.endPicker.dateValue = WRDateAtMinuteOfDay([NSDate date], settings.activeEndMinute, self.store.calendar);
    BOOL loginEnabled = settings.launchAtLogin;
    if (@available(macOS 13.0, *)) {
        SMAppServiceStatus status = SMAppService.mainAppService.status;
        loginEnabled = status == SMAppServiceStatusEnabled || status == SMAppServiceStatusRequiresApproval;
    }
    self.loginCheck.state = loginEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.settingsMessageLabel.stringValue = @"";
}

- (void)updateNotificationStatus {
    if (!self.notificationStatusLabel) {
        return;
    }
    switch (self.scheduler.authorizationStatus) {
        case UNAuthorizationStatusAuthorized:
        case UNAuthorizationStatusProvisional:
            self.notificationStatusLabel.stringValue = @"起身系统横幅已允许；护眼和起身还会优先显示屏幕提示。声音由上方开关控制。";
            self.notificationStatusLabel.textColor = WRUICyan(0.88);
            self.notificationSettingsButton.hidden = YES;
            break;
        case UNAuthorizationStatusDenied:
            self.notificationStatusLabel.stringValue = @"系统横幅已关闭：护眼与起身屏幕提示仍可用；饮水横幅不会出现。";
            self.notificationStatusLabel.textColor = [NSColor colorWithCalibratedRed:1 green:0.62 blue:0.42 alpha:0.95];
            self.notificationSettingsButton.hidden = NO;
            break;
        case UNAuthorizationStatusNotDetermined:
            self.notificationStatusLabel.stringValue = @"首次运行时请允许通知；起身会同时使用横幅和屏幕提示，护眼使用屏幕倒计时。";
            self.notificationStatusLabel.textColor = WRUIWarmWhite(0.62);
            self.notificationSettingsButton.hidden = YES;
            break;
        default:
            self.notificationStatusLabel.stringValue = @"正在读取系统通知状态…";
            self.notificationSettingsButton.hidden = NO;
            break;
    }
}

- (void)storeChanged:(NSNotification *)notification {
    [self refreshAnimated:NO];
}

- (void)settingsChanged:(NSNotification *)notification {
    [self refreshSettingsControls];
    [self refreshAnimated:NO];
}

- (void)notificationStatusChanged:(NSNotification *)notification {
    [self updateNotificationStatus];
}

- (void)accessibilityOptionsChanged:(NSNotification *)notification {
    [self applyAccessibilityAppearance];
    [self.view setNeedsDisplay:YES];
}

- (void)applyAccessibilityAppearance {
    BOOL reduceTransparency = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency;
    BOOL increaseContrast = NSWorkspace.sharedWorkspace.accessibilityDisplayShouldIncreaseContrast;
    if (reduceTransparency) {
        self.backgroundView.blendingMode = NSVisualEffectBlendingModeWithinWindow;
        self.backgroundView.material = NSVisualEffectMaterialMenu;
        self.backgroundView.layer.backgroundColor = WRUIGraphite(0.99).CGColor;
    } else {
        self.backgroundView.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        self.backgroundView.material = NSVisualEffectMaterialHUDWindow;
        self.backgroundView.layer.backgroundColor = WRUIGraphite(increaseContrast ? 0.82 : 0.55).CGColor;
    }
}

@end
