// WGMetalGlassFrameScheduler.m
#import "WGMetalGlassFrameScheduler.h"

@interface WGMetalGlassFrameScheduler ()
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *samples; // @{@"p": NSValue, @"t": NSNumber}
@property (nonatomic, assign) BOOL needsRender;
@property (nonatomic, assign) NSUInteger lensMotionGeneration;
@property (nonatomic, assign) CGPoint latestSamplePosition;
@end

@implementation WGMetalGlassFrameScheduler

- (instancetype)init {
    self = [super init];
    if (self) _samples = [NSMutableArray array];
    return self;
}

- (void)start {
    if (self.displayLink) return;
    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(onDisplayLink:)];
    if (@available(iOS 15.0, *)) self.displayLink.preferredFrameRateRange = CAFrameRateRangeMake(30, 60, 60);
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)stop { [self.displayLink invalidate]; self.displayLink = nil; }

- (void)setNeedsRender { self.needsRender = YES; }

- (void)appendSamplePosition:(CGPoint)point time:(NSTimeInterval)time {
    self.latestSamplePosition = point;
    self.lensMotionGeneration += 1;
    [self.samples addObject:@{@"p": [NSValue valueWithCGPoint:point], @"t": @(time)}];
    [self pruneSamplesBefore:time - 0.12];
    [self setNeedsRender];
}

- (void)pruneSamplesBefore:(NSTimeInterval)time {
    while (self.samples.count && [self.samples.firstObject[@"t"] doubleValue] < time) {
        [self.samples removeObjectAtIndex:0];
    }
}

- (void)onDisplayLink:(CADisplayLink *)link {
    if (!self.needsRender) return;
    self.needsRender = NO;
    if (self.onFrame) self.onFrame();
}
@end
