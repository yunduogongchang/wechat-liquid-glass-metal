// WGThemeManager.m
#import "WGThemeManager.h"

NSString *const WGThemeDidChangeNotification = @"WGThemeDidChangeNotification";
NSString *const WGThemeListDidChangeNotification = @"WGThemeListDidChangeNotification";

static NSString *const kCurrentThemeFileName = @"current.wxtheme";

@implementation WGThemeManager {
    WGTheme *_currentTheme;
    NSArray<WGTheme *> *_installedThemes;
}

+ (instancetype)shared {
    static WGThemeManager *s; static dispatch_once_t t;
    dispatch_once(&t, ^{ s = [WGThemeManager new]; [s reloadInstalledThemes]; [s loadCurrentTheme]; });
    return s;
}

- (NSString *)themesDirectory {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dir = [docs stringByAppendingPathComponent:@"WeChatGlass/Themes"];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

- (void)reloadInstalledThemes {
    NSMutableArray *out = [NSMutableArray array];
    NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:self.themesDirectory error:nil] ?: @[];
    for (NSString *f in files) {
        if (![[f pathExtension].lowercaseString isEqualToString:@"wxtheme"] &&
            ![[f pathExtension].lowercaseString isEqualToString:@"json"]) continue;
        WGTheme *t = [WGTheme themeWithFileAtPath:[self.themesDirectory stringByAppendingPathComponent:f] error:nil];
        if (t) [out addObject:t];
    }
    _installedThemes = [out copy];
    [[NSNotificationCenter defaultCenter] postNotificationName:WGThemeListDidChangeNotification object:self];
}

- (BOOL)installThemeData:(NSData *)data fileName:(NSString *)fileName error:(NSError **)error {
    WGTheme *t = [WGTheme themeWithData:data error:error];
    if (!t) return NO;
    NSString *name = fileName.length ? fileName : [NSString stringWithFormat:@"%@.wxtheme", t.name];
    if (![name hasSuffix:@".wxtheme"] && ![name hasSuffix:@".json"]) name = [name stringByAppendingString:@".wxtheme"];
    NSString *dest = [self.themesDirectory stringByAppendingPathComponent:name];
    if (![data writeToFile:dest options:NSDataWritingAtomic error:error]) return NO;
    [self reloadInstalledThemes];
    return YES;
}

- (BOOL)installThemeAtURL:(NSURL *)url error:(NSError **)error {
    BOOL access = [url startAccessingSecurityScopedResource];
    NSData *d = [NSData dataWithContentsOfURL:url options:0 error:error];
    if (access) [url stopAccessingSecurityScopedResource];
    if (!d) return NO;
    return [self installThemeData:d fileName:url.lastPathComponent error:error];
}

- (void)loadCurrentTheme {
    NSString *p = [self.themesDirectory stringByAppendingPathComponent:kCurrentThemeFileName];
    _currentTheme = [WGTheme themeWithFileAtPath:p error:nil];
}

- (void)applyTheme:(WGTheme *)theme {
    _currentTheme = theme;
    NSString *p = [self.themesDirectory stringByAppendingPathComponent:kCurrentThemeFileName];
    if (theme) {
        [[theme jsonData] writeToFile:p atomically:YES];
    } else {
        [[NSFileManager defaultManager] removeItemAtPath:p error:nil];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:WGThemeDidChangeNotification object:self];
}

- (void)deleteTheme:(WGTheme *)theme {
    if (theme.sourcePath) [[NSFileManager defaultManager] removeItemAtPath:theme.sourcePath error:nil];
    if (_currentTheme == theme) [self applyTheme:nil];
    [self reloadInstalledThemes];
}

- (WGTheme *)currentTheme { return _currentTheme; }
- (NSArray<WGTheme *> *)installedThemes { return _installedThemes ?: @[]; }
@end
