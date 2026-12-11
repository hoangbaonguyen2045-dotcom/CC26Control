#import "CC26LiquidGlass.h"
#import <QuartzCore/QuartzCore.h>

static NSInteger const kCC26GlassBlurTag = 26001;
static NSInteger const kCC26GlassTintTag = 26002;
static NSString *const kCC26RimLayerName = @"CC26LiquidGlassRim";

@implementation CC26LiquidGlass

+ (void)applyLiquidGlassToView:(UIView *)view
                  cornerRadius:(CGFloat)cornerRadius
                     isCompact:(BOOL)isCompact
                     intensity:(CGFloat)intensity
                  enableMotion:(BOOL)enableMotion {
    if (!view) return;

    CGFloat clampedIntensity = MAX(0.2, MIN(1.0, intensity));
    view.layer.cornerRadius = cornerRadius;
    if (@available(iOS 13.0, *)) {
        view.layer.cornerCurve = isCompact ? kCACornerCurveCircular : kCACornerCurveContinuous;
    }

    // Remove legacy opaque/dark fill if needed while keeping subviews crisp
    view.clipsToBounds = YES;

    // 1. Real-time translucent backdrop layer
    UIVisualEffectView *blurView = (UIVisualEffectView *)[view viewWithTag:kCC26GlassBlurTag];
    if (!blurView) {
        UIBlurEffect *effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        blurView = [[UIVisualEffectView alloc] initWithEffect:effect];
        blurView.tag = kCC26GlassBlurTag;
        blurView.userInteractionEnabled = NO;
        blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        blurView.frame = view.bounds;
        [view insertSubview:blurView atIndex:0];
    }
    blurView.frame = view.bounds;
    blurView.alpha = 0.72 * clampedIntensity;

    // 2. Subtle inner refraction tint
    UIView *tintView = [view viewWithTag:kCC26GlassTintTag];
    if (!tintView) {
        tintView = [[UIView alloc] initWithFrame:view.bounds];
        tintView.tag = kCC26GlassTintTag;
        tintView.userInteractionEnabled = NO;
        tintView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [view insertSubview:tintView aboveSubview:blurView];
    }
    tintView.frame = view.bounds;
    tintView.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.08 * clampedIntensity];

    // 3. Specular Liquid Glass rim gradient
    [self updateSpecularHighlightForView:view cornerRadius:cornerRadius];

    // 4. Optional subtle parallax reaction to device tilt
    if (enableMotion && view.motionEffects.count == 0) {
        UIInterpolatingMotionEffect *tiltX = [[UIInterpolatingMotionEffect alloc]
            initWithKeyPath:@"center.x"
                       type:UIInterpolatingMotionEffectTypeTiltAlongHorizontalAxis];
        tiltX.minimumRelativeValue = @(-2.5);
        tiltX.maximumRelativeValue = @(2.5);

        UIInterpolatingMotionEffect *tiltY = [[UIInterpolatingMotionEffect alloc]
            initWithKeyPath:@"center.y"
                       type:UIInterpolatingMotionEffectTypeTiltAlongVerticalAxis];
        tiltY.minimumRelativeValue = @(-2.5);
        tiltY.maximumRelativeValue = @(2.5);

        UIMotionEffectGroup *group = [[UIMotionEffectGroup alloc] init];
        group.motionEffects = @[tiltX, tiltY];
        [view addMotionEffect:group];
    }
}

+ (void)updateSpecularHighlightForView:(UIView *)view cornerRadius:(CGFloat)cornerRadius {
    CAGradientLayer *existingRim = nil;
    for (CALayer *sub in view.layer.sublayers) {
        if ([sub.name isEqualToString:kCC26RimLayerName] && [sub isKindOfClass:[CAGradientLayer class]]) {
            existingRim = (CAGradientLayer *)sub;
            break;
        }
    }

    if (!existingRim) {
        existingRim = [CAGradientLayer layer];
        existingRim.name = kCC26RimLayerName;
        existingRim.startPoint = CGPointMake(0.0, 0.0);
        existingRim.endPoint = CGPointMake(1.0, 1.0);
        existingRim.colors = @[
            (id)[[UIColor whiteColor] colorWithAlphaComponent:0.48].CGColor,
            (id)[[UIColor whiteColor] colorWithAlphaComponent:0.10].CGColor,
            (id)[[UIColor whiteColor] colorWithAlphaComponent:0.26].CGColor
        ];
        [view.layer addSublayer:existingRim];
    }

    existingRim.frame = view.bounds;

    CAShapeLayer *mask = [CAShapeLayer layer];
    UIBezierPath *outer = [UIBezierPath bezierPathWithRoundedRect:view.bounds cornerRadius:cornerRadius];
    UIBezierPath *inner = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(view.bounds, 1.1, 1.1)
                                                     cornerRadius:MAX(0, cornerRadius - 1.1)];
    [outer appendPath:[inner bezierPathByReversingPath]];
    mask.path = outer.CGPath;
    existingRim.mask = mask;
}

+ (UIView *)createGlassPillButtonWithSystemImage:(NSString *)symbolName
                                           title:(nullable NSString *)title
                                            size:(CGSize)size {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(0, 0, size.width, size.height);
    btn.tintColor = [UIColor whiteColor];

    CGFloat radius = size.height / 2.0;
    [self applyLiquidGlassToView:btn cornerRadius:radius isCompact:(size.width == size.height) intensity:0.95 enableMotion:NO];

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:(title ? 15.0 : 18.0)
                                                                                      weight:UIImageSymbolWeightSemibold];
    UIImage *img = [UIImage systemImageNamed:symbolName withConfiguration:cfg];
    [btn setImage:img forState:UIControlStateNormal];

    if (title.length > 0) {
        [btn setTitle:[NSString stringWithFormat:@" %@", title] forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightSemibold];
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    }
    return btn;
}

@end
