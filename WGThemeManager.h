// WGThemeManager.h — 盒子存哪、当前用哪个、换了怎么通知聊天页
#import <Foundation/Foundation.h>
#import "WGTheme.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString *const WGThemeDidChangeNotification; // 当前主题变了，聊天页重刷
extern NSString *const WGThemeListDidChangeNotification;

@interface WGThemeManager : NSObject
+ (instancetype)shared;
@property (nonatomic, strong, readonly, nullable) WGTheme *currentTheme;
@property (nonatomic, strong, readonly) NSArray<WGTheme *> *installedThemes;

- (NSString *)themesDirectory; // Documents/WeChatGlass/Themes
- (BOOL)installThemeData:(NSData *)data fileName:(NSString *)fileName error:(NSError **)error;
- (BOOL)installThemeAtURL:(NSURL *)url error:(NSError **)error; // 从文件选择器 / 分享进来的
- (void)applyTheme:(nullable WGTheme *)theme; // nil = 恢复微信默认
- (void)deleteTheme:(WGTheme *)theme;
- (void)reloadInstalledThemes;
@end

NS_ASSUME_NONNULL_END
