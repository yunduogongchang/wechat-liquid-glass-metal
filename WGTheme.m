// WGTheme.m
#import "WGTheme.h"

UIColor * _Nullable WGColorFromHex(NSString * _Nullable hex, UIColor * _Nullable fallback) {
    if (![hex isKindOfClass:[NSString class]] || hex.length == 0) return fallback;
    NSString *s = [[hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
                   stringByReplacingOccurrencesOfString:@"#" withString:@""];
    if (s.length != 6 && s.length != 8) return fallback;
    unsigned long long v = 0;
    [[NSScanner scannerWithString:s] scanHexLongLong:&v];
    CGFloat a = 1, r, g, b;
    if (s.length == 8) { a = ((v >> 24) & 0xFF) / 255.0; r = ((v >> 16) & 0xFF) / 255.0; g = ((v >> 8) & 0xFF) / 255.0; b = (v & 0xFF) / 255.0; }
    else { r = ((v >> 16) & 0xFF) / 255.0; g = ((v >> 8) & 0xFF) / 255.0; b = (v & 0xFF) / 255.0; }
    return [UIColor colorWithRed:r green:g blue:b alpha:a];
}

static UIImage *WGImageFromDataURL(NSString *s) {
    if (![s isKindOfClass:[NSString class]]) return nil;
    NSString *b64 = s;
    NSRange comma = [s rangeOfString:@","];
    if ([s hasPrefix:@"data:"] && comma.location != NSNotFound) b64 = [s substringFromIndex:comma.location + 1];
    NSData *d = [[NSData alloc] initWithBase64EncodedString:b64 options:NSDataBase64DecodingIgnoreUnknownCharacters];
    return d ? [UIImage imageWithData:d] : nil;
}

@implementation WGBubbleStyle
+ (instancetype)styleWithDictionary:(NSDictionary *)dict images:(NSDictionary<NSString *, UIImage *> *)images key:(NSString *)imageKey {
    WGBubbleStyle *s = [WGBubbleStyle new];
    dict = [dict isKindOfClass:[NSDictionary class]] ? dict : @{};
    s.tintColor = WGColorFromHex(dict[@"tint"], [UIColor systemBlueColor]);
    s.tintAlpha = [dict[@"tintAlpha"] respondsToSelector:@selector(floatValue)] ? [dict[@"tintAlpha"] floatValue] : 0.35;
    s.glassStyle = [dict[@"glassStyle"] isKindOfClass:[NSString class]] ? dict[@"glassStyle"] : @"regular";
    s.cornerRadius = [dict[@"cornerRadius"] respondsToSelector:@selector(floatValue)] ? [dict[@"cornerRadius"] floatValue] : 18;
    if (s.cornerRadius <= 0) s.cornerRadius = 18;
    s.textColor = WGColorFromHex(dict[@"textColor"], nil);
    s.image = images[imageKey];
    return s;
}
- (NSDictionary *)dictionaryRepresentation {
    return @{@"tintAlpha": @(self.tintAlpha), @"glassStyle": self.glassStyle ?: @"regular", @"cornerRadius": @(self.cornerRadius)};
}
@end

@implementation WGTheme
+ (nullable instancetype)themeWithData:(NSData *)data error:(NSError **)error {
    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:error];
    if (![json isKindOfClass:[NSDictionary class]]) return nil;
    if (![json[@"format"] isEqualToString:@"wechat-glass-theme"]) {
        if (error) *error = [NSError errorWithDomain:@"WeChatGlass" code:1001 userInfo:@{NSLocalizedDescriptionKey: @"不是 WeChatGlass 主题盒子：缺少 format=wechat-glass-theme"}];
        return nil;
    }
    // 先解 images（Base64 内嵌图）
    NSMutableDictionary<NSString *, UIImage *> *images = [NSMutableDictionary dictionary];
    NSDictionary *imgDict = json[@"images"];
    if ([imgDict isKindOfClass:[NSDictionary class]]) {
        for (NSString *k in imgDict) { UIImage *im = WGImageFromDataURL(imgDict[k]); if (im) images[k] = im; }
    }
    WGTheme *t = [WGTheme new];
    t.name = [json[@"name"] isKindOfClass:[NSString class]] ? json[@"name"] : @"未命名盒子";
    t.author = json[@"author"];
    t.kind = [json[@"kind"] isEqualToString:@"theme"] ? WGThemeKindTheme : WGThemeKindBubble;
    NSDictionary *bubble = json[@"bubble"];
    bubble = [bubble isKindOfClass:[NSDictionary class]] ? bubble : @{};
    t.useGlass = bubble[@"useGlass"] ? [bubble[@"useGlass"] boolValue] : YES;
    t.incoming = [WGBubbleStyle styleWithDictionary:bubble[@"incoming"] images:images key:@"bubble_incoming"];
    t.outgoing = [WGBubbleStyle styleWithDictionary:bubble[@"outgoing"] images:images key:@"bubble_outgoing"];
    NSDictionary *theme = json[@"theme"];
    if ([theme isKindOfClass:[NSDictionary class]]) {
        t.chatBackgroundColor = WGColorFromHex(theme[@"chatBackgroundColor"], nil);
    }
    t.chatBackgroundImage = images[@"chatBackground"];
    return t;
}
+ (nullable instancetype)themeWithFileAtPath:(NSString *)path error:(NSError **)error {
    NSData *d = [NSData dataWithContentsOfFile:path options:0 error:error];
    if (!d) return nil;
    WGTheme *t = [self themeWithData:d error:error];
    t.sourcePath = path;
    return t;
}
- (NSData *)jsonData {
    NSDictionary *json = @{
        @"format": @"wechat-glass-theme", @"version": @1, @"name": self.name ?: @"",
        @"kind": self.kind == WGThemeKindTheme ? @"theme" : @"bubble",
        @"bubble": @{@"incoming": [self.incoming dictionaryRepresentation],
                     @"outgoing": [self.outgoing dictionaryRepresentation],
                     @"useGlass": @(self.useGlass)},
    };
    return [NSJSONSerialization dataWithJSONObject:json options:NSJSONWritingPrettyPrinted error:nil];
}
@end
