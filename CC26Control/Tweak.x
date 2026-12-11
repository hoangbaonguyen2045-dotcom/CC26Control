#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <objc/runtime.h>
#import <roothide.h>
#import "CC26LiquidGlass.h"
#import "CC26LayoutManager.h"
#import "CC26EditOverlay.h"

#define CC26_PREFS_CHANGED_NOTIFICATION "com.cc26.control/ReloadPrefs"

@interface CCSModuleRepository : NSObject
+ (instancetype)sharedRepository;
- (NSArray<NSString *> *)loadableModuleIdentifiers;
- (NSDictionary *)moduleMetadataForModuleIdentifier:(NSString *)identifier;
@end

@interface CCUIModuleInstance : NSObject
@property (nonatomic, readonly) id metadata;
@property (nonatomic, readonly) UIViewController *module;
@end

@interface CCUIContentModuleContainerViewController : UIViewController
@property (nonatomic, copy) NSString *moduleIdentifier;
@property (nonatomic, strong) UIView *backgroundView;
@property (nonatomic, strong) UIView *contentContainerView;
@end

@interface CCUIModuleCollectionViewController : UIViewController
@property (nonatomic, strong) NSDictionary<NSString *, CCUIContentModuleContainerViewController *> *moduleContainerViewByIdentifier;
- (void)cc26_refreshLayoutAnimated:(BOOL)animated;
@end

@interface CCUIModularControlCenterOverlayViewController : UIViewController
@property (nonatomic, strong) CCUIModuleCollectionViewController *moduleCollectionViewController;
@property (nonatomic, strong) UIView *cc26_headerContainer;
@property (nonatomic, strong) UIButton *cc26_addButton;
@property (nonatomic, strong) UIButton *cc26_powerButton;
@property (nonatomic, strong) UIButton *cc26_addControlPill;
@property (nonatomic, strong) CC26PageRailView *cc26_pageRail;
- (void)cc26_setupiOS26Chrome;
- (void)cc26_updateChromeVisibility;
- (void)cc26_handleEditTap;
- (void)cc26_handleBlankLongPress:(UILongPressGestureRecognizer *)gr;
- (void)cc26_handlePowerHold:(UILongPressGestureRecognizer *)gr;
- (void)cc26_handlePageSwipe:(UISwipeGestureRecognizer *)swipe;
- (void)cc26_openControlsGallery;
@end

@interface SpringBoard : UIApplication
- (void)_powerDownNow;
@end

@interface SBPowerDownViewController : UIViewController
@end

static NSMutableDictionary<NSString *, CC26ModuleChromeView *> *gChromeViews = nil;

static void CC26ReloadPrefsCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    [[CC26LayoutManager sharedManager] reloadPreferences];
}

%group CC26Hooks

%hook CCUIModularControlCenterOverlayViewController

%property (nonatomic, strong) UIView *cc26_headerContainer;
%property (nonatomic, strong) UIButton *cc26_addButton;
%property (nonatomic, strong) UIButton *cc26_powerButton;
%property (nonatomic, strong) UIButton *cc26_addControlPill;
%property (nonatomic, strong) CC26PageRailView *cc26_pageRail;

- (void)viewDidLoad {
    %orig;
    if (![CC26LayoutManager sharedManager].enabled) return;
    [self cc26_setupiOS26Chrome];
}

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if (![CC26LayoutManager sharedManager].enabled) return;
    [self cc26_updateChromeVisibility];
}

- (void)viewDidLayoutSubviews {
    %orig;
    if (![CC26LayoutManager sharedManager].enabled) return;

    CGFloat topInset = self.view.safeAreaInsets.top;
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;

    if (self.cc26_headerContainer) {
        self.cc26_headerContainer.frame = CGRectMake(20, MAX(48, topInset + 8), width - 40, 40);
        self.cc26_addButton.frame = CGRectMake(0, 0, 38, 38);
        self.cc26_powerButton.frame = CGRectMake(self.cc26_headerContainer.bounds.size.width - 38, 0, 38, 38);
    }

    if (self.cc26_pageRail) {
        self.cc26_pageRail.frame = CGRectMake(width - 32, (height - 200) / 2.0, 28, 200);
        self.cc26_pageRail.pageCount = [[CC26LayoutManager sharedManager] totalPages];
        self.cc26_pageRail.selectedPage = [CC26LayoutManager sharedManager].currentPage;
        [self.cc26_pageRail reloadDots];
    }

    if (self.cc26_addControlPill) {
        CGFloat pillW = 200;
        CGFloat pillH = 44;
        self.cc26_addControlPill.frame = CGRectMake((width - pillW) / 2.0, height - self.view.safeAreaInsets.bottom - 64, pillW, pillH);
    }
}

%new
- (void)cc26_setupiOS26Chrome {
    if (self.cc26_headerContainer) return;

    // 1. Header container (+ on left, Power on right)
    self.cc26_headerContainer = [[UIView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.cc26_headerContainer];

    self.cc26_addButton = (UIButton *)[CC26LiquidGlass createGlassPillButtonWithSystemImage:@"plus" title:nil size:CGSizeMake(38, 38)];
    [self.cc26_addButton addTarget:self action:@selector(cc26_handleEditTap) forControlEvents:UIControlEventTouchUpInside];
    [self.cc26_headerContainer addSubview:self.cc26_addButton];

    self.cc26_powerButton = (UIButton *)[CC26LiquidGlass createGlassPillButtonWithSystemImage:@"power" title:nil size:CGSizeMake(38, 38)];
    UILongPressGestureRecognizer *powerHold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(cc26_handlePowerHold:)];
    powerHold.minimumPressDuration = 0.45;
    [self.cc26_powerButton addGestureRecognizer:powerHold];
    [self.cc26_headerContainer addSubview:self.cc26_powerButton];

    // 2. Right-edge multi-page rail
    self.cc26_pageRail = [[CC26PageRailView alloc] initWithFrame:CGRectZero];
    __weak typeof(self) weakSelf = self;
    self.cc26_pageRail.onSelectPage = ^(NSInteger page) {
        [CC26LayoutManager sharedManager].currentPage = page;
        UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [haptic impactOccurred];
        [weakSelf.moduleCollectionViewController cc26_refreshLayoutAnimated:YES];
    };
    [self.view addSubview:self.cc26_pageRail];

    // 3. Bottom "Thêm điều khiển" pill in Edit Mode
    self.cc26_addControlPill = (UIButton *)[CC26LiquidGlass createGlassPillButtonWithSystemImage:@"plus.circle.fill"
                                                                                           title:@"Thêm điều khiển"
                                                                                            size:CGSizeMake(200, 44)];
    [self.cc26_addControlPill addTarget:self action:@selector(cc26_openControlsGallery) forControlEvents:UIControlEventTouchUpInside];
    self.cc26_addControlPill.alpha = 0.0;
    [self.view addSubview:self.cc26_addControlPill];

    // 4. Long press blank space to toggle Edit Mode (like iOS 26)
    UILongPressGestureRecognizer *blankLongPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(cc26_handleBlankLongPress:)];
    blankLongPress.minimumPressDuration = 0.55;
    [self.view addGestureRecognizer:blankLongPress];

    // 5. Vertical swipe to switch pages
    UISwipeGestureRecognizer *swipeUp = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(cc26_handlePageSwipe:)];
    swipeUp.direction = UISwipeGestureRecognizerDirectionUp;
    [self.view addGestureRecognizer:swipeUp];

    UISwipeGestureRecognizer *swipeDown = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(cc26_handlePageSwipe:)];
    swipeDown.direction = UISwipeGestureRecognizerDirectionDown;
    [self.view addGestureRecognizer:swipeDown];
}

%new
- (void)cc26_updateChromeVisibility {
    CC26LayoutManager *mgr = [CC26LayoutManager sharedManager];
    self.cc26_powerButton.hidden = !mgr.showPowerButton;
    self.cc26_pageRail.hidden = !mgr.multiPageEnabled;
    self.cc26_addControlPill.alpha = mgr.isEditMode ? 1.0 : 0.0;

    NSString *editIcon = mgr.isEditMode ? @"checkmark" : @"plus";
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:18.0 weight:UIImageSymbolWeightSemibold];
    [self.cc26_addButton setImage:[UIImage systemImageNamed:editIcon withConfiguration:cfg] forState:UIControlStateNormal];
}

%new
- (void)cc26_handleEditTap {
    CC26LayoutManager *mgr = [CC26LayoutManager sharedManager];
    mgr.isEditMode = !mgr.isEditMode;
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    [haptic impactOccurred];

    [UIView animateWithDuration:0.25 animations:^{
        [self cc26_updateChromeVisibility];
    }];
    [self.moduleCollectionViewController cc26_refreshLayoutAnimated:YES];
}

%new
- (void)cc26_handleBlankLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state == UIGestureRecognizerStateBegan) {
        [self cc26_handleEditTap];
    }
}

%new
- (void)cc26_handlePowerHold:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
    [haptic impactOccurred];

    SpringBoard *sb = (SpringBoard *)[UIApplication sharedApplication];
    if ([sb respondsToSelector:@selector(_powerDownNow)]) {
        [sb _powerDownNow];
    }
}

%new
- (void)cc26_handlePageSwipe:(UISwipeGestureRecognizer *)swipe {
    CC26LayoutManager *mgr = [CC26LayoutManager sharedManager];
    if (!mgr.multiPageEnabled) return;

    NSInteger total = [mgr totalPages];
    if (swipe.direction == UISwipeGestureRecognizerDirectionUp && mgr.currentPage + 1 < total) {
        mgr.currentPage += 1;
    } else if (swipe.direction == UISwipeGestureRecognizerDirectionDown && mgr.currentPage > 0) {
        mgr.currentPage -= 1;
    } else {
        return;
    }

    self.cc26_pageRail.selectedPage = mgr.currentPage;
    [self.cc26_pageRail reloadDots];
    [self.moduleCollectionViewController cc26_refreshLayoutAnimated:YES];
}

%new
- (void)cc26_openControlsGallery {
    CC26ControlsGalleryViewController *gallery = [[CC26ControlsGalleryViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    NSMutableArray *items = [NSMutableArray array];

    Class repoCls = NSClassFromString(@"CCSModuleRepository");
    if (repoCls && [repoCls respondsToSelector:@selector(sharedRepository)]) {
        CCSModuleRepository *repo = [repoCls sharedRepository];
        NSArray<NSString *> *ids = [repo loadableModuleIdentifiers];
        for (NSString *modId in ids) {
            NSString *displayName = [[modId componentsSeparatedByString:@"."] lastObject] ?: modId;
            [items addObject:@{ @"id": modId, @"name": displayName }];
        }
    }
    gallery.availableModules = items;
    __weak typeof(self) weakSelf = self;
    gallery.onPickModule = ^(NSString *moduleIdentifier) {
        CC26LayoutManager *mgr = [CC26LayoutManager sharedManager];
        [mgr addModuleWithIdentifier:moduleIdentifier onPage:mgr.currentPage];
        [weakSelf.moduleCollectionViewController cc26_refreshLayoutAnimated:YES];
    };

    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:gallery];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

%end

%hook CCUIContentModuleContainerViewController

- (void)viewDidLayoutSubviews {
    %orig;
    CC26LayoutManager *mgr = [CC26LayoutManager sharedManager];
    if (!mgr.enabled) return;

    UIView *targetView = self.backgroundView ?: self.view;
    BOOL isCompact = (ABS(targetView.bounds.size.width - targetView.bounds.size.height) < 4.0) && (targetView.bounds.size.width < 96.0);
    CGFloat radius = (mgr.circularIcons && isCompact) ? (targetView.bounds.size.width / 2.0) : 24.0;

    [CC26LiquidGlass applyLiquidGlassToView:targetView
                                cornerRadius:radius
                                   isCompact:isCompact
                                   intensity:mgr.glassIntensity
                                enableMotion:mgr.enableMotion];

    if (self.contentContainerView) {
        self.contentContainerView.layer.cornerRadius = radius;
        self.contentContainerView.clipsToBounds = YES;
    }
}

%end

%hook CCUIModuleCollectionViewController

- (void)viewDidLayoutSubviews {
    %orig;
    if (![CC26LayoutManager sharedManager].enabled) return;
    [self cc26_refreshLayoutAnimated:NO];
}

%new
- (void)cc26_refreshLayoutAnimated:(BOOL)animated {
    CC26LayoutManager *mgr = [CC26LayoutManager sharedManager];
    if (!gChromeViews) gChromeViews = [NSMutableDictionary dictionary];

    CGFloat screenW = self.view.bounds.size.width;
    CGFloat horizontalMargin = 28.0;
    CGFloat rightRailReserve = mgr.multiPageEnabled ? 22.0 : 0.0;
    CGFloat spacing = 14.0;
    CGFloat usableW = screenW - (horizontalMargin * 2.0) - rightRailReserve;
    CGFloat cellSize = (usableW - (3.0 * spacing)) / 4.0;
    CGFloat topOrigin = 104.0;

    NSDictionary<NSString *, CCUIContentModuleContainerViewController *> *containers = self.moduleContainerViewByIdentifier;
    if (!containers) return;

    void (^applyFrames)(void) = ^{
        [containers enumerateKeysAndObjectsUsingBlock:^(NSString *modId, CCUIContentModuleContainerViewController *vc, BOOL *stop) {
            [mgr ensurePlacementForIdentifier:modId defaultWidth:1 defaultHeight:1];
            CC26ModulePlacement *p = [mgr placementForIdentifier:modId];
            if (!p) {
                vc.view.alpha = 0.0;
                return;
            }

            BOOL onCurrentPage = (!mgr.multiPageEnabled || p.page == mgr.currentPage);
            vc.view.alpha = onCurrentPage ? 1.0 : 0.0;
            vc.view.userInteractionEnabled = onCurrentPage;

            if (onCurrentPage) {
                CGFloat x = horizontalMargin + p.col * (cellSize + spacing);
                CGFloat y = topOrigin + p.row * (cellSize + spacing);
                CGFloat w = p.width * cellSize + (p.width - 1) * spacing;
                CGFloat h = p.height * cellSize + (p.height - 1) * spacing;
                vc.view.frame = CGRectMake(x, y, w, h);
            }

            CC26ModuleChromeView *chrome = gChromeViews[modId];
            if (!chrome) {
                chrome = [[CC26ModuleChromeView alloc] initWithFrame:vc.view.bounds moduleIdentifier:modId];
                chrome.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                __weak typeof(self) weakSelf = self;
                chrome.onRemove = ^(NSString *identifier) {
                    [[CC26LayoutManager sharedManager] removeModuleWithIdentifier:identifier];
                    [weakSelf cc26_refreshLayoutAnimated:YES];
                };
                chrome.onResizeGesture = ^(NSString *identifier, UIPanGestureRecognizer *pan) {
                    if (pan.state == UIGestureRecognizerStateEnded) {
                        CGPoint delta = [pan translationInView:vc.view];
                        CC26ModulePlacement *cur = [[CC26LayoutManager sharedManager] placementForIdentifier:identifier];
                        NSInteger newW = cur.width + (delta.x > 24 ? 1 : (delta.x < -24 ? -1 : 0));
                        NSInteger newH = cur.height + (delta.y > 24 ? 1 : (delta.y < -24 ? -1 : 0));
                        [[CC26LayoutManager sharedManager] resizeIdentifier:identifier width:newW height:newH];
                        [weakSelf cc26_refreshLayoutAnimated:YES];
                    }
                };
                chrome.onDragGesture = ^(NSString *identifier, UIPanGestureRecognizer *pan) {
                    if (pan.state == UIGestureRecognizerStateEnded) {
                        CGPoint loc = [pan locationInView:weakSelf.view];
                        NSInteger col = (NSInteger)round((loc.x - horizontalMargin - cellSize / 2.0) / (cellSize + spacing));
                        NSInteger row = (NSInteger)round((loc.y - topOrigin - cellSize / 2.0) / (cellSize + spacing));
                        [[CC26LayoutManager sharedManager] moveIdentifier:identifier toPage:mgr.currentPage col:col row:row];
                        [weakSelf cc26_refreshLayoutAnimated:YES];
                    }
                };
                gChromeViews[modId] = chrome;
                [vc.view addSubview:chrome];
            }
            chrome.frame = vc.view.bounds;
            [chrome setEditing:(mgr.isEditMode && onCurrentPage) animated:animated];
            [vc.view bringSubviewToFront:chrome];
        }];
    };

    if (animated) {
        [UIView animateWithDuration:0.28 delay:0 usingSpringWithDamping:0.84 initialSpringVelocity:0.4 options:UIViewAnimationOptionCurveEaseInOut animations:applyFrames completion:nil];
    } else {
        applyFrames();
    }
}

%end

%end

%ctor {
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        CC26ReloadPrefsCallback,
        CFSTR(CC26_PREFS_CHANGED_NOTIFICATION),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately
    );
    %init(CC26Hooks);
}
