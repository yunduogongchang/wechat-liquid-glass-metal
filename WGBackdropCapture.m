// WGBackdropCapture.m
#import "WGBackdropCapture.h"

@implementation WGBackdropCapture

+ (UIImage *)captureView:(UIView *)view rect:(CGRect)rect excludingViews:(NSArray<UIView *> *)exclude {
    if (!view || CGRectIsEmpty(rect)) return nil;
    // 先把玻璃层藏起来再截，截完恢复，否则玻璃会拍到自己。
    NSMutableArray<UIView *> *hidden = [NSMutableArray array];
    for (UIView *v in exclude) { if (!v.hidden) { v.hidden = YES; [hidden addObject:v]; } }
    UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
    fmt.scale = [UIScreen mainScreen].scale;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:rect.size format:fmt];
    UIImage *img = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGContextTranslateCTM(ctx.CGContext, -rect.origin.x, -rect.origin.y);
        [view drawViewHierarchyInRect:view.bounds afterScreenUpdates:NO];
    }];
    for (UIView *v in hidden) v.hidden = NO;
    return img;
}
@end
