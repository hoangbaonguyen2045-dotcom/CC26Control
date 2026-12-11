#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, CC26ModuleSizePreset) {
    CC26ModuleSize1x1 = 0, // Small circular control
    CC26ModuleSize2x1 = 1, // Double-width horizontal pill
    CC26ModuleSize3x1 = 2, // Triple-width horizontal
    CC26ModuleSize4x1 = 3, // Quadruple-width horizontal
    CC26ModuleSize1x2 = 4, // Double-height vertical
    CC26ModuleSize2x2 = 5  // Double width & height
};

@interface CC26ModulePlacement : NSObject <NSSecureCoding>
@property (nonatomic, copy) NSString *moduleIdentifier;
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) NSInteger col;
@property (nonatomic, assign) NSInteger row;
@property (nonatomic, assign) NSInteger width;
@property (nonatomic, assign) NSInteger height;
@end

@interface CC26LayoutManager : NSObject

@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL circularIcons;
@property (nonatomic, assign) BOOL showPowerButton;
@property (nonatomic, assign) BOOL multiPageEnabled;
@property (nonatomic, assign) BOOL enableMotion;
@property (nonatomic, assign) CGFloat glassIntensity;
@property (nonatomic, assign) BOOL isEditMode;
@property (nonatomic, assign) NSInteger currentPage;

+ (instancetype)sharedManager;
- (void)reloadPreferences;
- (void)saveLayout;
- (void)resetLayoutToDefault;

- (NSArray<CC26ModulePlacement *> *)placementsForPage:(NSInteger)page;
- (nullable CC26ModulePlacement *)placementForIdentifier:(NSString *)identifier;
- (void)ensurePlacementForIdentifier:(NSString *)identifier defaultWidth:(NSInteger)w defaultHeight:(NSInteger)h;
- (void)moveIdentifier:(NSString *)identifier toPage:(NSInteger)page col:(NSInteger)col row:(NSInteger)row;
- (void)resizeIdentifier:(NSString *)identifier width:(NSInteger)width height:(NSInteger)height;
- (void)addModuleWithIdentifier:(NSString *)identifier onPage:(NSInteger)page;
- (void)removeModuleWithIdentifier:(NSString *)identifier;
- (NSInteger)totalPages;

@end

NS_ASSUME_NONNULL_END
