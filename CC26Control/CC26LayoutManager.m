#import "CC26LayoutManager.h"
#import <roothide.h>

static NSString *const kCC26PrefsPath = @"/var/mobile/Library/Preferences/com.cc26.control.plist";
static NSString *const kCC26LayoutPath = @"/var/mobile/Library/Preferences/com.cc26.control.layout.plist";

@implementation CC26ModulePlacement

+ (BOOL)supportsSecureCoding {
    return YES;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:self.moduleIdentifier forKey:@"id"];
    [coder encodeInteger:self.page forKey:@"page"];
    [coder encodeInteger:self.col forKey:@"col"];
    [coder encodeInteger:self.row forKey:@"row"];
    [coder encodeInteger:self.width forKey:@"w"];
    [coder encodeInteger:self.height forKey:@"h"];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super init];
    if (self) {
        _moduleIdentifier = [coder decodeObjectOfClass:[NSString class] forKey:@"id"] ?: @"";
        _page = [coder decodeIntegerForKey:@"page"];
        _col = [coder decodeIntegerForKey:@"col"];
        _row = [coder decodeIntegerForKey:@"row"];
        _width = MAX(1, [coder decodeIntegerForKey:@"w"]);
        _height = MAX(1, [coder decodeIntegerForKey:@"h"]);
    }
    return self;
}

@end

@interface CC26LayoutManager ()
@property (nonatomic, strong) NSMutableArray<CC26ModulePlacement *> *placements;
@end

@implementation CC26LayoutManager

+ (instancetype)sharedManager {
    static CC26LayoutManager *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[CC26LayoutManager alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _placements = [NSMutableArray array];
        [self reloadPreferences];
        [self loadLayout];
    }
    return self;
}

- (void)reloadPreferences {
    NSString *resolvedPath = jbroot(kCC26PrefsPath);
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:resolvedPath];
    if (!prefs) {
        prefs = [NSDictionary dictionaryWithContentsOfFile:kCC26PrefsPath];
    }

    self.enabled = prefs[@"enabled"] ? [prefs[@"enabled"] boolValue] : YES;
    self.circularIcons = prefs[@"circularIcons"] ? [prefs[@"circularIcons"] boolValue] : YES;
    self.showPowerButton = prefs[@"showPowerButton"] ? [prefs[@"showPowerButton"] boolValue] : YES;
    self.multiPageEnabled = prefs[@"multiPageEnabled"] ? [prefs[@"multiPageEnabled"] boolValue] : YES;
    self.enableMotion = prefs[@"enableMotion"] ? [prefs[@"enableMotion"] boolValue] : YES;
    self.glassIntensity = prefs[@"glassIntensity"] ? [prefs[@"glassIntensity"] floatValue] : 0.90f;
}

- (void)loadLayout {
    NSString *resolvedLayoutPath = jbroot(kCC26LayoutPath);
    NSData *data = [NSData dataWithContentsOfFile:resolvedLayoutPath];
    if (!data) {
        data = [NSData dataWithContentsOfFile:kCC26LayoutPath];
    }
    if (data) {
        NSError *err = nil;
        NSSet *classes = [NSSet setWithObjects:[NSArray class], [CC26ModulePlacement class], nil];
        NSArray *decoded = [NSKeyedUnarchiver unarchivedObjectOfClasses:classes fromData:data error:&err];
        if (decoded && !err) {
            self.placements = [decoded mutableCopy];
            return;
        }
    }
    [self resetLayoutToDefault];
}

- (void)saveLayout {
    NSError *err = nil;
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:self.placements requiringSecureCoding:YES error:&err];
    if (data && !err) {
        NSString *resolvedPath = jbroot(kCC26LayoutPath);
        if (![data writeToFile:resolvedPath atomically:YES]) {
            [data writeToFile:kCC26LayoutPath atomically:YES];
        }
    }
}

- (void)resetLayoutToDefault {
    [self.placements removeAllObjects];

    // Page 0: Favorites (iOS 26 style default layout)
    [self addSeed:@"com.apple.control-center.ConnectivityModule" page:0 col:0 row:0 w:2 h:2];
    [self addSeed:@"com.apple.mediaremote.controlcenter.audio" page:0 col:2 row:0 w:2 h:2];
    [self addSeed:@"com.apple.control-center.DisplayModule" page:0 col:2 row:2 w:1 h:2];
    [self addSeed:@"com.apple.control-center.AudioModule" page:0 col:3 row:2 w:1 h:2];
    [self addSeed:@"com.apple.control-center.OrientationLockModule" page:0 col:0 row:2 w:1 h:1];
    [self addSeed:@"com.apple.FocusUIModule" page:0 col:0 row:3 w:2 h:1];
    [self addSeed:@"com.apple.control-center.FlashlightModule" page:0 col:0 row:4 w:1 h:1];
    [self addSeed:@"com.apple.control-center.CameraModule" page:0 col:1 row:4 w:1 h:1];
    [self addSeed:@"com.apple.control-center.LowPowerModule" page:0 col:2 row:4 w:1 h:1];
    [self addSeed:@"com.apple.replaykit.controlcenter.screencapture" page:0 col:3 row:4 w:1 h:1];

    [self saveLayout];
}

- (void)addSeed:(NSString *)identifier page:(NSInteger)page col:(NSInteger)col row:(NSInteger)row w:(NSInteger)w h:(NSInteger)h {
    CC26ModulePlacement *p = [[CC26ModulePlacement alloc] init];
    p.moduleIdentifier = identifier;
    p.page = page;
    p.col = col;
    p.row = row;
    p.width = w;
    p.height = h;
    [self.placements addObject:p];
}

- (NSArray<CC26ModulePlacement *> *)placementsForPage:(NSInteger)page {
    NSMutableArray *result = [NSMutableArray array];
    for (CC26ModulePlacement *p in self.placements) {
        if (p.page == page) [result addObject:p];
    }
    return result;
}

- (nullable CC26ModulePlacement *)placementForIdentifier:(NSString *)identifier {
    for (CC26ModulePlacement *p in self.placements) {
        if ([p.moduleIdentifier isEqualToString:identifier]) {
            return p;
        }
    }
    return nil;
}

- (void)ensurePlacementForIdentifier:(NSString *)identifier defaultWidth:(NSInteger)w defaultHeight:(NSInteger)h {
    if ([self placementForIdentifier:identifier]) return;
    // Find first open slot on current or last page
    NSInteger targetPage = MAX(0, self.currentPage);
    NSArray<CC26ModulePlacement *> *pageItems = [self placementsForPage:targetPage];
    NSInteger nextRow = 0;
    for (CC26ModulePlacement *item in pageItems) {
        nextRow = MAX(nextRow, item.row + item.height);
    }
    if (nextRow + h > 7 && self.multiPageEnabled) {
        targetPage += 1;
        nextRow = 0;
    }
    [self addSeed:identifier page:targetPage col:0 row:nextRow w:MAX(1, w) h:MAX(1, h)];
    [self saveLayout];
}

- (void)moveIdentifier:(NSString *)identifier toPage:(NSInteger)page col:(NSInteger)col row:(NSInteger)row {
    CC26ModulePlacement *p = [self placementForIdentifier:identifier];
    if (!p) return;
    p.page = MAX(0, page);
    p.col = MAX(0, MIN(4 - p.width, col));
    p.row = MAX(0, MIN(7 - p.height, row));
    [self saveLayout];
}

- (void)resizeIdentifier:(NSString *)identifier width:(NSInteger)width height:(NSInteger)height {
    CC26ModulePlacement *p = [self placementForIdentifier:identifier];
    if (!p) return;
    p.width = MAX(1, MIN(4, width));
    p.height = MAX(1, MIN(2, height));
    if (p.col + p.width > 4) {
        p.col = 4 - p.width;
    }
    [self saveLayout];
}

- (void)addModuleWithIdentifier:(NSString *)identifier onPage:(NSInteger)page {
    [self ensurePlacementForIdentifier:identifier defaultWidth:1 defaultHeight:1];
}

- (void)removeModuleWithIdentifier:(NSString *)identifier {
    CC26ModulePlacement *target = [self placementForIdentifier:identifier];
    if (target) {
        [self.placements removeObject:target];
        [self saveLayout];
    }
}

- (NSInteger)totalPages {
    if (!self.multiPageEnabled) return 1;
    NSInteger maxPage = 0;
    for (CC26ModulePlacement *p in self.placements) {
        maxPage = MAX(maxPage, p.page);
    }
    // Always keep at least 3 pages (Favorites, Media/Home, Connectivity/Custom) + 1 empty "+" page in edit mode
    return MAX(maxPage + 1, self.isEditMode ? maxPage + 2 : 3);
}

@end
