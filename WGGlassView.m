// WGGlassView.m
#import "WGGlassView.h"

@interface WGGlassView ()
@property (nonatomic, strong) UIVisualEffectView *effectView;
@property (nonatomic, strong) UIImageView *imageView; // 可选的气泡底图
@end

@implementation WGGlassView

+ (instancetype)glassBubbleViewWithStyle:(WGBubbleStyle *)style isOutgoing:(BOOL)isOutgoing {
    WGGlassView *v = [[self alloc] initWithFrame:CGRectZero];
    [v applyStyle:style];
    v.layer.masksToBounds = NO;
    return v;
}

+ (instancetype)glassContainerWithTint:(UIColor *)tint cornerRadius:(CGFloat)radius isInteractive:(BOOL)interactive {
    WGGlassView *v = [[self alloc] initWithFrame:CGRectZero];
    WGBubbleStyle *s = [WGBubbleStyle new];
    s.tintColor = tint ?: [UIColor systemBlueColor];
    s.tintAlpha = 0.3;
    s.cornerRadius = radius > 0 ? radius : 20;
    s.glassStyle = @"regular";
    [v applyStyle:s];
    return v;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        _effectView = [[UIVisualEffectView alloc] initWithEffect:nil];
        _effectView.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:_effectView];
        [NSLayoutConstraint activateConstraints:@[
            [_effectView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_effectView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [_effectView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [_effectView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        ]];
    }
    return self;
}

- (UIView *)contentView { return _effectView.contentView; }

- (void)applyStyle:(WGBubbleStyle *)style {
    if (!style) return;
    // 1) 有底图：图在最下层，玻璃在上层
    if (style.image) {
        if (!_imageView) {
            _imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
            _imageView.contentMode = UIViewContentModeScaleToFill;
            _imageView.translatesAutoresizingMaskIntoConstraints = NO;
            [self insertSubview:_imageView belowSubview:_effectView];
            [NSLayoutConstraint activateConstraints:@[
                [_imageView.topAnchor constraintEqualToAnchor:self.topAnchor],
                [_imageView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
                [_imageView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
                [_imageView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
            ]];
        }
        _imageView.image = style.image;
    } else if (_imageView) {
        [_imageView removeFromSuperview]; _imageView = nil;
    }

    // 2) 玻璃效果：iOS 26 用官方 UIGlassEffect，以下用毛玻璃
    UIColor *tint = [style.tintColor colorWithAlphaComponent:style.tintAlpha];
    if (@available(iOS 26.0, *)) {
        // UIGlassEffect 无参初始化，之后再配 tint / interactive；
        // 不要写 UIGlassEffect(style:) 这种不存在的初始化方法。
        UIGlassEffect *effect = [[UIGlassEffect alloc] init];
        effect.tintColor = tint;
        effect.isInteractive = YES;
        _effectView.effect = effect;
        // 圆角：Xcode 26 SDK 可改用 view.cornerConfiguration（UICornerConfiguration），
        // 这里用 layer.cornerRadius 保证在各 SDK 下都能编译，效果在实机上再调。
        _effectView.layer.cornerRadius = style.cornerRadius;
        _effectView.clipsToBounds = YES;
    } else {
        _effectView.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        _effectView.layer.cornerRadius = style.cornerRadius;
        _effectView.clipsToBounds = YES;
        // 降级时用一层半透明着色补 tint
        _effectView.backgroundColor = tint;
    }
    self.layer.cornerRadius = style.cornerRadius;
}

@end
