#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@protocol CC26EditOverlayDelegate <NSObject>
- (void)cc26_didTapAddControl;
- (void)cc26_didSelectPage:(NSInteger)page;
- (void)cc26_didToggleEditMode:(BOOL)editMode;
- (void)cc26_didTriggerPowerMenu;
@end

@interface CC26ModuleChromeView : UIView
@property (nonatomic, copy) NSString *moduleIdentifier;
@property (nonatomic, strong) UIButton *removeButton;
@property (nonatomic, strong) UIView *resizeHandleView;
@property (nonatomic, copy) void (^onRemove)(NSString *identifier);
@property (nonatomic, copy) void (^onResizeGesture)(NSString *identifier, UIPanGestureRecognizer *pan);
@property (nonatomic, copy) void (^onDragGesture)(NSString *identifier, UIPanGestureRecognizer *pan);
- (instancetype)initWithFrame:(CGRect)frame moduleIdentifier:(NSString *)identifier;
- (void)setEditing:(BOOL)editing animated:(BOOL)animated;
@end

@interface CC26PageRailView : UIView
@property (nonatomic, assign) NSInteger pageCount;
@property (nonatomic, assign) NSInteger selectedPage;
@property (nonatomic, copy) void (^onSelectPage)(NSInteger page);
- (void)reloadDots;
@end

@interface CC26ControlsGalleryViewController : UITableViewController
@property (nonatomic, strong) NSArray<NSDictionary *> *availableModules;
@property (nonatomic, copy) void (^onPickModule)(NSString *moduleIdentifier);
@end

NS_ASSUME_NONNULL_END
