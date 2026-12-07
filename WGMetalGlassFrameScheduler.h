// WGMetalGlassFrameScheduler.h — 帧调度器
// 对应 ThemeBox 的 TBLiquidGlassFrameScheduler：
//   CADisplayLink 驱动，只在需要时渲染；记录触摸采样点并按时间裁剪，
//   拖动 / 触摸时才高频重绘，静止时不烧电、不烧 GPU。
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface WGMetalGlassFrameScheduler : NSObject
@property (nonatomic, copy, nullable) void (^onFrame)(void); // 每帧回调：重绘一次
- (void)setNeedsRender;                 // 标记脏，下一帧重绘
- (void)appendSamplePosition:(CGPoint)point time:(NSTimeInterval)time; // 触摸采样
- (void)pruneSamplesBefore:(NSTimeInterval)time; // 裁掉 120ms 以前的采样
@property (nonatomic, assign, readonly) NSUInteger lensMotionGeneration; // 每次触摸 +1
@property (nonatomic, assign, readonly) CGPoint latestSamplePosition;
- (void)start;
- (void)stop;
@end

NS_ASSUME_NONNULL_END
