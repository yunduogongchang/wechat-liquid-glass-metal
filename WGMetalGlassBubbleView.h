// WGMetalGlassBubbleView.h — Metal 液态玻璃气泡视图
// 对应 ThemeBox 的 TBLiquidGlassView / TBLiquidLensView：
//   MTKView 做渲染面 + Backdrop 捕获 + Renderer + FrameScheduler 三件套。
//   触摸 / 拖动时更新 touchPoint，眩光会跟着手指走。
// Metal 不可用时，调用方应改用 WGGlassView（UIGlassEffect / 毛玻璃降级）。
#import <UIKit/UIKit.h>
#import <MetalKit/MetalKit.h>
#import "WGMetalGlassConfiguration.h"
#import "WGTheme.h"

NS_ASSUME_NONNULL_BEGIN

@interface WGMetalGlassBubbleView : MTKView <MTKViewDelegate>
@property (nonatomic, strong) WGMetalGlassConfiguration *configuration;
@property (nonatomic, strong, nullable) WGBubbleStyle *bubbleStyle; // 主题里的气泡样式
@property (nonatomic, assign) BOOL isOutgoing;

+ (instancetype)bubbleViewWithStyle:(WGBubbleStyle *)style isOutgoing:(BOOL)outgoing;

// 背景变了（滚动、换壁纸）就调这个，下一帧重新截背景重绘。
- (void)refreshBackdrop;
@end

NS_ASSUME_NONNULL_END
