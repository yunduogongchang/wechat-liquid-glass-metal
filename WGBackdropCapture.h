// WGBackdropCapture.h — 背景捕获
// 对应 ThemeBox 的 TBBackdropView / captureBackdrop：
//   把玻璃后面的内容（聊天背景、别的气泡、文字）截一张图，
//   转成 Metal 纹理给 Shader 当折射源。玻璃本身不参与截图，否则会越截越糊。
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface WGBackdropCapture : NSObject
// 截取 view 在 rect 区域内的内容，排除 exclude 里的视图（玻璃层本身）。
+ (nullable UIImage *)captureView:(UIView *)view
                             rect:(CGRect)rect
                  excludingViews:(NSArray<UIView *> *)exclude;
@end

NS_ASSUME_NONNULL_END
