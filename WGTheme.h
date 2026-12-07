// WGTheme.h — 气泡盒子 / 主题盒子的数据模型
// 一个 .wxtheme 文件 = 一份 JSON，见 README.md 里的格式说明。
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, WGThemeKind) {
    WGThemeKindBubble = 0, // 只换气泡
    WGThemeKindTheme  = 1, // 气泡 + 聊天背景
};

@interface WGBubbleStyle : NSObject
@property (nonatomic, strong) UIColor *tintColor;      // 玻璃着色
@property (nonatomic, assign) CGFloat tintAlpha;       // 0~1
@property (nonatomic, copy)   NSString *glassStyle;    // regular / clear
@property (nonatomic, assign) CGFloat cornerRadius;    // 默认 18
@property (nonatomic, strong, nullable) UIColor *textColor;
@property (nonatomic, strong, nullable) UIImage *image; // 可选的气泡底图
+ (instancetype)styleWithDictionary:(NSDictionary *)dict images:(NSDictionary<NSString *, UIImage *> *)images key:(NSString *)imageKey;
- (NSDictionary *)dictionaryRepresentation;
@end

@interface WGTheme : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy, nullable) NSString *author;
@property (nonatomic, assign) WGThemeKind kind;
@property (nonatomic, strong) WGBubbleStyle *incoming; // 对方 / 左边气泡
@property (nonatomic, strong) WGBubbleStyle *outgoing; // 自己 / 右边气泡
@property (nonatomic, assign) BOOL useGlass;           // 默认 YES
@property (nonatomic, strong, nullable) UIColor *chatBackgroundColor;
@property (nonatomic, strong, nullable) UIImage *chatBackgroundImage;
@property (nonatomic, strong, nullable) NSString *sourcePath; // 盒子在磁盘上的路径

+ (nullable instancetype)themeWithData:(NSData *)data error:(NSError **)error;
+ (nullable instancetype)themeWithFileAtPath:(NSString *)path error:(NSError **)error;
- (NSData *)jsonData;
@end

// 把 #RRGGBB / #AARRGGBB 转成 UIColor，主题 JSON 里所有颜色都走这个。
// fallback 可为 nil（表示没有颜色时返回 nil），之前声明漏了 nullable，
// Theos 默认 -Werror 会把传 nil 当成错误导致编译失败。
UIColor * _Nullable WGColorFromHex(NSString * _Nullable hex, UIColor * _Nullable fallback);

NS_ASSUME_NONNULL_END
