#import "CC26EditOverlay.h"
#import "CC26LiquidGlass.h"

@implementation CC26ModuleChromeView

- (instancetype)initWithFrame:(CGRect)frame moduleIdentifier:(NSString *)identifier {
    self = [super initWithFrame:frame];
    if (self) {
        _moduleIdentifier = [identifier copy];
        self.userInteractionEnabled = YES;

        // Top-left "-" remove badge (iOS 26 style)
        _removeButton = [UIButton buttonWithType:UIButtonTypeCustom];
        _removeButton.frame = CGRectMake(-6, -6, 26, 26);
        _removeButton.layer.cornerRadius = 13;
        _removeButton.backgroundColor = [UIColor colorWithWhite:0.85 alpha:0.92];
        UIImageSymbolConfiguration *minusCfg = [UIImageSymbolConfiguration configurationWithPointSize:12 weight:UIImageSymbolWeightBold];
        [_removeButton setImage:[UIImage systemImageNamed:@"minus" withConfiguration:minusCfg] forState:UIControlStateNormal];
        _removeButton.tintColor = [UIColor blackColor];
        [_removeButton addTarget:self action:@selector(handleRemoveTap) forControlEvents:UIControlEventTouchUpInside];
        _removeButton.alpha = 0.0;
        [self addSubview:_removeButton];

        // Bottom-right curved resize handle (iOS 26 style)
        _resizeHandleView = [[UIView alloc] initWithFrame:CGRectMake(frame.size.width - 24, frame.size.height - 24, 24, 24)];
        _resizeHandleView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin;
        _resizeHandleView.alpha = 0.0;

        CAShapeLayer *arc = [CAShapeLayer layer];
        UIBezierPath *path = [UIBezierPath bezierPath];
        [path moveToPoint:CGPointMake(18, 6)];
        [path addArcWithCenter:CGPointMake(10, 6) radius:8 startAngle:0 endAngle:M_PI_2 clockwise:YES];
        arc.path = path.CGPath;
        arc.strokeColor = [[UIColor whiteColor] colorWithAlphaComponent:0.9].CGColor;
        arc.fillColor = [UIColor clearColor].CGColor;
        arc.lineWidth = 3.0;
        arc.lineCap = kCALineCapRound;
        [_resizeHandleView.layer addSublayer:arc];
        [self addSubview:_resizeHandleView];

        UIPanGestureRecognizer *resizePan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleResizePan:)];
        [_resizeHandleView addGestureRecognizer:resizePan];

        UIPanGestureRecognizer *dragPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDragPan:)];
        [self addGestureRecognizer:dragPan];
    }
    return self;
}

- (void)handleRemoveTap {
    if (self.onRemove) self.onRemove(self.moduleIdentifier);
}

- (void)handleResizePan:(UIPanGestureRecognizer *)pan {
    if (self.onResizeGesture) self.onResizeGesture(self.moduleIdentifier, pan);
}

- (void)handleDragPan:(UIPanGestureRecognizer *)pan {
    if (self.onDragGesture) self.onDragGesture(self.moduleIdentifier, pan);
}

- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
    self.userInteractionEnabled = editing;
    void (^animations)(void) = ^{
        self.removeButton.alpha = editing ? 1.0 : 0.0;
        self.resizeHandleView.alpha = editing ? 1.0 : 0.0;
        self.removeButton.transform = editing ? CGAffineTransformIdentity : CGAffineTransformMakeScale(0.6, 0.6);
    };
    if (animated) {
        [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:animations completion:nil];
    } else {
        animations();
    }
}

@end

@implementation CC26PageRailView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _pageCount = 3;
        _selectedPage = 0;
        self.backgroundColor = [UIColor clearColor];
    }
    return self;
}

- (void)reloadDots {
    for (UIView *v in self.subviews) {
        [v removeFromSuperview];
    }

    NSArray<NSString *> *icons = @[@"heart.fill", @"music.note", @"antenna.radiowaves.left.and.right"];
    CGFloat itemSize = 24.0;
    CGFloat spacing = 10.0;
    CGFloat totalHeight = self.pageCount * itemSize + MAX(0, self.pageCount - 1) * spacing;
    CGFloat startY = (self.bounds.size.height - totalHeight) / 2.0;

    for (NSInteger i = 0; i < self.pageCount; i++) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake((self.bounds.size.width - itemSize) / 2.0, startY + i * (itemSize + spacing), itemSize, itemSize);
        btn.tag = i;
        BOOL isSelected = (i == self.selectedPage);

        NSString *symbol = (i < (NSInteger)icons.count) ? icons[i] : @"circle.fill";
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:(i < 3 ? 12.0 : 7.0)
                                                                                          weight:UIImageSymbolWeightSemibold];
        [btn setImage:[UIImage systemImageNamed:symbol withConfiguration:cfg] forState:UIControlStateNormal];
        btn.tintColor = isSelected ? [UIColor whiteColor] : [[UIColor whiteColor] colorWithAlphaComponent:0.40];
        btn.backgroundColor = isSelected ? [[UIColor whiteColor] colorWithAlphaComponent:0.18] : [UIColor clearColor];
        btn.layer.cornerRadius = itemSize / 2.0;

        [btn addTarget:self action:@selector(handleDotTap:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:btn];
    }
}

- (void)handleDotTap:(UIButton *)sender {
    self.selectedPage = sender.tag;
    [self reloadDots];
    if (self.onSelectPage) self.onSelectPage(sender.tag);
}

@end

@implementation CC26ControlsGalleryViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Thêm điều khiển";
    self.tableView.backgroundColor = [UIColor clearColor];
    self.view.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.94];

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self
                                                                                           action:@selector(dismissSelf)];
}

- (void)dismissSelf {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.availableModules.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"CC26GalleryCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellId];
        cell.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.06];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.6];
    }
    NSDictionary *item = self.availableModules[indexPath.row];
    cell.textLabel.text = item[@"name"] ?: item[@"id"];
    cell.detailTextLabel.text = item[@"id"];
    cell.imageView.image = [UIImage systemImageNamed:@"plus.circle.fill"];
    cell.imageView.tintColor = [UIColor systemBlueColor];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = self.availableModules[indexPath.row];
    if (self.onPickModule && item[@"id"]) {
        self.onPickModule(item[@"id"]);
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
