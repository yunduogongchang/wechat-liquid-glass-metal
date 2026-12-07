// WGGlassScope.m
#import "WGGlassScope.h"

static NSString *const kPrefix = @"WGGlassScope.";

@implementation WGGlassScope

+ (instancetype)shared {
    static WGGlassScope *s; static dispatch_once_t t;
    dispatch_once(&t, ^{ s = [WGGlassScope new]; [s load]; });
    return s;
}

- (void)load {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    // 没存过就用默认值，存过就按存的来（用 objectForKey 判断是不是第一次）
    self.enabled = [d objectForKey:[kPrefix stringByAppendingString:@"enabled"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"enabled"]] : YES;
    self.incomingEnabled = [d objectForKey:[kPrefix stringByAppendingString:@"incoming"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"incoming"]] : YES;
    self.outgoingEnabled = [d objectForKey:[kPrefix stringByAppendingString:@"outgoing"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"outgoing"]] : YES;
    self.textOnly = [d objectForKey:[kPrefix stringByAppendingString:@"textOnly"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"textOnly"]] : YES;
    self.excludeNativeGlass = [d objectForKey:[kPrefix stringByAppendingString:@"excludeNativeGlass"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"excludeNativeGlass"]] : YES;
    self.excludeNavigationBar = [d objectForKey:[kPrefix stringByAppendingString:@"excludeNavigationBar"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"excludeNavigationBar"]] : YES;
    self.excludeTabBar = [d objectForKey:[kPrefix stringByAppendingString:@"excludeTabBar"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"excludeTabBar"]] : YES;
    self.excludeInputBar = [d objectForKey:[kPrefix stringByAppendingString:@"excludeInputBar"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"excludeInputBar"]] : YES;
    self.excludeSystemMessages = [d objectForKey:[kPrefix stringByAppendingString:@"excludeSystem"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"excludeSystem"]] : YES;
    self.chatOnly = [d objectForKey:[kPrefix stringByAppendingString:@"chatOnly"]] ? [d boolForKey:[kPrefix stringByAppendingString:@"chatOnly"]] : YES;
}

- (void)save {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setBool:self.enabled forKey:[kPrefix stringByAppendingString:@"enabled"]];
    [d setBool:self.incomingEnabled forKey:[kPrefix stringByAppendingString:@"incoming"]];
    [d setBool:self.outgoingEnabled forKey:[kPrefix stringByAppendingString:@"outgoing"]];
    [d setBool:self.textOnly forKey:[kPrefix stringByAppendingString:@"textOnly"]];
    [d setBool:self.excludeNativeGlass forKey:[kPrefix stringByAppendingString:@"excludeNativeGlass"]];
    [d setBool:self.excludeNavigationBar forKey:[kPrefix stringByAppendingString:@"excludeNavigationBar"]];
    [d setBool:self.excludeTabBar forKey:[kPrefix stringByAppendingString:@"excludeTabBar"]];
    [d setBool:self.excludeInputBar forKey:[kPrefix stringByAppendingString:@"excludeInputBar"]];
    [d setBool:self.excludeSystemMessages forKey:[kPrefix stringByAppendingString:@"excludeSystem"]];
    [d setBool:self.chatOnly forKey:[kPrefix stringByAppendingString:@"chatOnly"]];
    [d synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"WGThemeDidChangeNotification" object:nil];
}

- (void)resetToDefaults {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    for (NSString *k in @[@"enabled", @"incoming", @"outgoing", @"textOnly", @"excludeNativeGlass", @"excludeNavigationBar", @"excludeTabBar", @"excludeInputBar", @"excludeSystem", @"chatOnly"]) {
        [d removeObjectForKey:[kPrefix stringByAppendingString:k]];
    }
    [self load]; [self save];
}

+ (BOOL)isViewInsideNativeGlassOrChrome:(UIView *)view {
    UIView *v = view;
    while (v) {
        NSString *cls = NSStringFromClass([v class]);
        // 原生玻璃：UIGlassEffect 宿主、系统玻璃容器、导航栏、TabBar
        if ([cls containsString:@"Glass"] || [cls containsString:@"UIGlass"] ||
            [cls isEqualToString:@"UINavigationBar"] || [cls isEqualToString:@"UITabBar"] ||
            [cls containsString:@"InputBar"] || [cls containsString:@"Keyboard"] ||
            [cls containsString:@"UIInputSetHostView"]) return YES;
        // 子树里已经有玻璃效果视图的，也算打架
        for (UIView *sub in v.subviews) {
            if ([NSStringFromClass([sub class]) containsString:@"Glass"]) return YES;
            if ([sub isKindOfClass:[UIVisualEffectView class]]) {
                UIVisualEffectView *ev = (UIVisualEffectView *)sub;
                if (NSClassFromString(@"UIGlassEffect") && [ev.effect isKindOfClass:NSClassFromString(@"UIGlassEffect")]) return YES;
            }
        }
        v = v.superview;
    }
    return NO;
}

- (BOOL)shouldApplyToBubbleImageView:(UIImageView *)iv outgoing:(BOOL)outgoing cell:(UITableViewCell *)cell {
    if (!self.enabled) return NO;
    if (outgoing && !self.outgoingEnabled) return NO;
    if (!outgoing && !self.incomingEnabled) return NO;
    if (!iv || !iv.image) return NO;

    // 只在聊天页：cell 必须在 UITableView 里，且不是朋友圈那种列表
    if (self.chatOnly) {
        UIView *v = iv;
        BOOL inTable = NO;
        while (v) { if ([v isKindOfClass:[UITableView class]]) { inTable = YES; break; } v = v.superview; }
        if (!inTable) return NO;
    }
    // 防打架：原生玻璃 / 导航栏 / TabBar / 输入框里的一律跳过
    if (self.excludeNativeGlass || self.excludeNavigationBar || self.excludeTabBar || self.excludeInputBar) {
        if ([WGGlassScope isViewInsideNativeGlassOrChrome:iv]) return NO;
    }
    // 系统消息：居中、没有收发方向、文字很短的提示，跳过
    if (self.excludeSystemMessages && cell) {
        // 系统消息的 cell 通常没有左右气泡图，或者气泡在正中间
        if (iv.superview && CGRectGetMidX(iv.frame) > 0) {
            CGFloat centerX = CGRectGetMidX(iv.frame);
            CGFloat parentW = iv.superview.bounds.size.width;
            if (parentW > 0 && fabs(centerX - parentW / 2) < 20 && iv.bounds.size.width > parentW * 0.6) return NO;
        }
    }
    // 只给文字气泡：旁边必须有 UILabel，且不能是图片 / 语音 / 视频那种大图
    if (self.textOnly) {
        BOOL hasText = NO;
        for (UIView *sib in iv.superview.subviews) {
            if ([sib isKindOfClass:[UILabel class]] && sib.bounds.size.width > 20) hasText = YES;
        }
        if (!hasText) return NO;
        // 图片气泡通常是正方形大图，文字气泡是横条，简单过滤
        if (iv.bounds.size.width > 0 && iv.bounds.size.height / iv.bounds.size.width > 1.2) return NO;
    }
    return YES;
}
@end
