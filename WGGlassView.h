// WGGlassView.h — 液态玻璃视图（UIKit）
// iOS 26：UIGlassEffect（官方 Liquid Glass）；iOS 26 以下：UIBlurEffect 毛玻璃降级。
// 玻璃是 Effect，不是 View 子类：UIGlassEffect 是 UIVisualEffect，
// 宿主是 UIVisualEffectView，内容必须加到 contentView 上。
#import <UIKit/UIKit.h>
#import "WGTheme.h"

NS_ASSUME_NONNULL_BEGIN

@interface WGGlassView : UIView
// 用一个气泡样式建一个玻璃气泡视图（圆角、着色都按主题来）
+ (instancetype)glassBubbleViewWithStyle:(WGBubbleStyle *)style
                              isOutgoing:(BOOL)isOutgoing;
// 通用玻璃容器：给设置页、悬浮球、工具条用
+ (instancetype)glassContainerWithTint:(nullable UIColor *)tint
                            cornerRadius:(CGFloat)radius
                           isInteractive:(BOOL)interactive;
@property (nonatomic, strong, readonly) UIView *contentView; // 往这里加文字 / 图片
- (void)applyStyle:(WGBubbleStyle *)style;
@end

NS_ASSUME_NONNULL_END
