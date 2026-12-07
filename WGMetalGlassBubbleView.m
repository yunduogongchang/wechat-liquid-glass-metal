// WGMetalGlassBubbleView.m
#import "WGMetalGlassBubbleView.h"
#import "WGMetalGlassRenderer.h"
#import "WGMetalGlassFrameScheduler.h"
#import "WGBackdropCapture.h"

@interface WGMetalGlassBubbleView ()
@property (nonatomic, strong) WGMetalGlassFrameScheduler *scheduler;
@property (nonatomic, assign) CVPixelBufferRef backdropPixelBuffer;
@property (nonatomic, assign) CGPoint touchPoint;
@end

@implementation WGMetalGlassBubbleView

+ (instancetype)bubbleViewWithStyle:(WGBubbleStyle *)style isOutgoing:(BOOL)outgoing {
    WGMetalGlassBubbleView *v = [[self alloc] initWithFrame:CGRectZero
                                                      device:[WGMetalGlassRenderer shared].device];
    v.bubbleStyle = style;
    v.isOutgoing = outgoing;
    v.configuration = [WGMetalGlassConfiguration configurationWithTint:style.tintColor
                                                                 alpha:style.tintAlpha
                                                          cornerRadius:style.cornerRadius];
    return v;
}

- (instancetype)initWithFrame:(CGRect)frame device:(id<MTLDevice>)device {
    self = [super initWithFrame:frame device:device];
    if (self) {
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
        self.colorPixelFormat = MTLPixelFormatBGRA8Unorm;
        self.framebufferOnly = NO;
        self.enableSetNeedsDisplay = YES;
        self.paused = YES; // 只由 FrameScheduler 驱动，不常驻 60fps
        self.delegate = self;
        self.touchPoint = CGPointMake(CGRectGetMidX(frame), CGRectGetMidY(frame));
        _scheduler = [WGMetalGlassFrameScheduler new];
        __weak typeof(self) weakSelf = self;
        _scheduler.onFrame = ^{ [weakSelf setNeedsDisplay]; };
        [_scheduler start];
        // 文字要放在玻璃上面：调用方把 UILabel 加到这里
        // （MTKView 本身是渲染面，文字是子视图，盖在上面）
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self refreshBackdrop];
}

- (void)refreshBackdrop {
    UIView *parent = self.superview;
    if (!parent || CGRectIsEmpty(self.frame)) return;
    CGRect rectInParent = [parent convertRect:self.frame fromView:self.superview];
    // 截背景时排除自己（玻璃层），否则会拍到上一帧的自己
    UIImage *bg = [WGBackdropCapture captureView:parent rect:rectInParent excludingViews:@[self]];
    if (!bg) return;
    if (_backdropPixelBuffer) { CVPixelBufferRelease(_backdropPixelBuffer); _backdropPixelBuffer = NULL; }
    _backdropPixelBuffer = [[WGMetalGlassRenderer shared] pixelBufferFromImage:bg];
    [_scheduler setNeedsRender];
}

// 触摸：眩光跟着手指走，同时记采样点给 FrameScheduler
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesBegan:touches withEvent:event];
    UITouch *t = touches.anyObject;
    self.touchPoint = [t locationInView:self];
    [_scheduler appendSamplePosition:self.touchPoint time:[NSDate timeIntervalSinceReferenceDate]];
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesMoved:touches withEvent:event];
    UITouch *t = touches.anyObject;
    self.touchPoint = [t locationInView:self];
    [_scheduler appendSamplePosition:self.touchPoint time:[NSDate timeIntervalSinceReferenceDate]];
}

#pragma mark - MTKViewDelegate

- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {
    [_scheduler setNeedsRender];
}

- (void)drawInMTKView:(MTKView *)view {
    if (!_backdropPixelBuffer || !view.currentDrawable) return;
    WGMetalGlassUniforms u = [self.configuration uniformsForSize:view.bounds.size
                                                           scale:[UIScreen mainScreen].scale
                                                      touchPoint:self.touchPoint];
    [[WGMetalGlassRenderer shared] renderBackdropPixelBuffer:_backdropPixelBuffer
                                                    uniforms:u
                                                    drawable:view.currentDrawable];
}

- (void)dealloc {
    [_scheduler stop];
    if (_backdropPixelBuffer) CVPixelBufferRelease(_backdropPixelBuffer);
}
@end
