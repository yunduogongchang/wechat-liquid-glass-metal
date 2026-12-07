// Tweak.xm — WeChatGlass 入口
// 设计原则：不写死微信某个版本的私有类名。
// 气泡换肤用“通用遍历 + 启发式识别”，在聊天 TableView 的 cell 布局完之后扫一遍，
// 找到像气泡的 UIImageView 就盖一层玻璃气泡。微信一更新，识别规则可能要微调，
// 见 README.md「实测微调」一节，不要直接 %hook 某个 WC 开头的类。
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "WGTheme.h"
#import "WGThemeManager.h"
#import "WGGlassView.h"
#import "WGMetalGlassRenderer.h"
#import "WGMetalGlassBubbleView.h"
#import "WGGlassScope.h"
#import "WGSettingsViewController.h"

#pragma mark - 气泡应用器

@interface WGThemeApplier : NSObject
+ (void)install;
+ (void)applyThemeToView:(UIView *)view;
@end

@implementation WGThemeApplier

+ (void)install {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // 交换 UITableViewCell -layoutSubviews：cell 排好版之后再换气泡，位置才对。
        Method orig = class_getInstanceMethod([UITableViewCell class], @selector(layoutSubviews));
        Method repl = class_getInstanceMethod(self, @selector(wg_layoutSubviews));
        method_exchangeImplementations(orig, repl);
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(themeDidChange)
                                                     name:WGThemeDidChangeNotification object:nil];
    });
}

+ (void)themeDidChange {
    // 主题一切换，正在显示的聊天页要重刷：让所有可见 cell 重新布局一次。
    dispatch_async(dispatch_get_main_queue(), ^{
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            [w setNeedsLayout]; [w layoutIfNeeded];
        }
    });
}

// 交换后的方法：先走原来的 layout，再换气泡。
- (void)wg_layoutSubviews {
    [self wg_layoutSubviews]; // 交换后，这里实际调的是原来的实现
    if (![self isKindOfClass:[UITableViewCell class]]) return;
    WGTheme *theme = [WGThemeManager shared].currentTheme;
    if (!theme || !theme.useGlass) {
        // 恢复默认：把之前盖的玻璃层去掉（Metal 版和 UIGlass 版都要清）
        for (UIView *v in [(UITableViewCell *)self contentView].subviews) {
            if ([v isKindOfClass:[WGGlassView class]] || [v isKindOfClass:[WGMetalGlassBubbleView class]]) [v removeFromSuperview];
        }
        return;
    }
    [WGThemeApplier applyThemeToView:(UIView *)self];
}

+ (void)applyThemeToView:(UIView *)view {
    if (!view) return;
    WGTheme *theme = [WGThemeManager shared].currentTheme;
    if (!theme) return;
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:[WGGlassView class]] || [sub isKindOfClass:[WGMetalGlassBubbleView class]]) continue;
        if ([sub isKindOfClass:[UIImageView class]] && [self isLikelyBubbleImageView:(UIImageView *)sub inView:view]) {
            [self replaceBubbleImageView:(UIImageView *)sub withTheme:theme];
        }
        [self applyThemeToView:sub];
    }
}

// 启发式识别：可拉伸图片 + 宽高像气泡 + 附近有文字。微信版本不同，
// 这里的阈值可能要调（见 README），不要把判断写得太死。
+ (BOOL)isLikelyBubbleImageView:(UIImageView *)iv inView:(UIView *)root {
    if (!iv.image) return NO;
    if (iv.bounds.size.width < 40 || iv.bounds.size.height < 28) return NO;
    if (iv.bounds.size.width > root.bounds.size.width * 0.85) return NO;
    UIEdgeInsets caps = iv.image.capInsets;
    BOOL stretchable = caps.top > 0 || caps.left > 0 || caps.bottom > 0 || caps.right > 0;
    if (!stretchable) return NO;
    // 旁边有没有文字 Label：有文字的气泡才换，头像 / 表情不动
    UIView *parent = iv.superview;
    for (UIView *sib in parent.subviews) {
        if ([sib isKindOfClass:[UILabel class]] && sib.bounds.size.width > 20) return YES;
    }
    return NO;
}

+ (void)replaceBubbleImageView:(UIImageView *)iv withTheme:(WGTheme *)theme {
    if (iv.tag == 0xBEEF) return; // 已经处理过
    // 判断是自己还是对方：气泡在屏幕右半边就是自己发的
    BOOL outgoing = CGRectGetMidX(iv.frame) > iv.superview.bounds.size.width / 2;
    // 细致分类 + 防打架：先过 Scope 这一关，不过就直接跳过，不盖玻璃。
    // 这样就不会和微信原生液态玻璃（导航栏 / TabBar / 输入框）打架。
    UITableViewCell *cell = nil;
    UIView *v = iv;
    while (v) { if ([v isKindOfClass:[UITableViewCell class]]) { cell = (UITableViewCell *)v; break; } v = v.superview; }
    if (![[WGGlassScope shared] shouldApplyToBubbleImageView:iv outgoing:outgoing cell:cell]) return;
    iv.tag = 0xBEEF;
    WGBubbleStyle *style = outgoing ? theme.outgoing : theme.incoming;
    // 同种方式：优先走 Metal 自定义渲染引擎（Backdrop -> Metal 纹理 -> Shader 折射），
    // Metal 不可用时再降级到 UIGlassEffect / 毛玻璃。
    UIView *glass;
    if ([WGMetalGlassRenderer shared].available) {
        glass = [WGMetalGlassBubbleView bubbleViewWithStyle:style isOutgoing:outgoing];
    } else {
        glass = [WGGlassView glassBubbleViewWithStyle:style isOutgoing:outgoing];
    }
    glass.frame = iv.frame;
    glass.autoresizingMask = iv.autoresizingMask;
    // 原图藏起来不删，恢复默认时还能回来；文字 Label 移到玻璃上面
    iv.hidden = YES;
    UIView *parent = iv.superview;
    [parent addSubview:glass];
    for (UIView *sib in parent.subviews) {
        if ([sib isKindOfClass:[UILabel class]]) {
            [parent bringSubviewToFront:sib];
            UILabel *label = (UILabel *)sib;
            if (style.textColor) label.textColor = style.textColor;
        }
    }
    [parent bringSubviewToFront:glass];
    // 文字要在玻璃上面：把 Label 再提到最前
    for (UIView *sib in parent.subviews) {
        if ([sib isKindOfClass:[UILabel class]]) [parent bringSubviewToFront:sib];
    }
}

@end

#pragma mark - 悬浮入口

static UIButton *WGSharedFloatingButton(void) {
    static UIButton *btn;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        btn = [UIButton buttonWithType:UIButtonTypeCustom];
        btn.frame = CGRectMake(0, 0, 52, 52);
        // 悬浮球本身也是玻璃：iOS 26 用 UIGlassEffect，以下用毛玻璃
        WGGlassView *glass = [WGGlassView glassContainerWithTint:[UIColor systemBlueColor] cornerRadius:26 isInteractive:YES];
        glass.frame = btn.bounds;
        glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        glass.userInteractionEnabled = NO;
        [btn addSubview:glass];
        UILabel *icon = [[UILabel alloc] initWithFrame:btn.bounds];
        icon.text = @"◍"; icon.textAlignment = NSTextAlignmentCenter;
        icon.font = [UIFont systemFontOfSize:24]; icon.textColor = [UIColor whiteColor];
        [btn addSubview:icon];
        [btn addTarget:[WGThemeApplier class] action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
        // 拖动悬浮球
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:[WGThemeApplier class] action:@selector(dragFloatingButton:)];
        [btn addGestureRecognizer:pan];
    });
    return btn;
}

@implementation WGThemeApplier (FloatingButton)
+ (void)openSettings {
    UIWindow *window = [UIApplication sharedApplication].keyWindow;
    UIViewController *root = window.rootViewController;
    while (root.presentedViewController) root = root.presentedViewController;
    WGSettingsViewController *vc = [WGSettingsViewController new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [root presentViewController:nav animated:YES completion:nil];
}
+ (void)dragFloatingButton:(UIPanGestureRecognizer *)pan {
    UIButton *btn = (UIButton *)pan.view;
    CGPoint t = [pan translationInView:btn.superview];
    btn.center = CGPointMake(btn.center.x + t.x, btn.center.y + t.y);
    [pan setTranslation:CGPointZero inView:btn.superview];
}
@end

%ctor {
    [WGThemeApplier install];
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        UIWindow *window = [UIApplication sharedApplication].keyWindow;
        if (!window) return;
        UIButton *btn = WGSharedFloatingButton();
        if (btn.superview != window) {
            btn.center = CGPointMake(window.bounds.size.width - 44, window.bounds.size.height - 180);
            [window addSubview:btn];
        }
        [window bringSubviewToFront:btn];
    }];
}
