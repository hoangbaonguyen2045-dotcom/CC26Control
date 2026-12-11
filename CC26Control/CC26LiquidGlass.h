#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CC26LiquidGlass : NSObject

+ (void)applyLiquidGlassToView:(UIView *)view
                  cornerRadius:(CGFloat)cornerRadius
                     isCompact:(BOOL)isCompact
                     intensity:(CGFloat)intensity
                  enableMotion:(BOOL)enableMotion;

+ (UIView *)createGlassPillButtonWithSystemImage:(NSString *)symbolName
                                           title:(nullable NSString *)title
                                            size:(CGSize)size;

+ (void)updateSpecularHighlightForView:(UIView *)view cornerRadius:(CGFloat)cornerRadius;

@end

NS_ASSUME_NONNULL_END
