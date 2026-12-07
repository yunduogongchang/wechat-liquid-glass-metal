// WGGlassScope.h — 细致分类 + 防打架开关
// 主题盒子的问题就在这里：它只有一个 enabledGlassBubble 总开关，
// 开了就全量上玻璃，微信原生液态玻璃（导航栏、TabBar、输入框、
// 悬浮按钮那套 iOS 26 玻璃）上面再盖一层，就会糊、会闪、会打架。
// 这一版把“哪些地方上玻璃”拆成细项，默认只给聊天文字气泡上，
// 原生玻璃的地方一律跳过。
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface WGGlassScope : NSObject
+ (instancetype)shared;

// 总开关
@property (nonatomic, assign) BOOL enabled;              // 默认 YES
// 分类：按收发、按消息类型
@property (nonatomic, assign) BOOL incomingEnabled;      // 对方气泡，默认 YES
@property (nonatomic, assign) BOOL outgoingEnabled;      // 自己气泡，默认 YES
@property (nonatomic, assign) BOOL textOnly;             // 只给文字气泡，默认 YES
// 防打架：原生玻璃 / 系统区域一律跳过
@property (nonatomic, assign) BOOL excludeNativeGlass;   // 已有 UIGlassEffect 的地方跳过，默认 YES
@property (nonatomic, assign) BOOL excludeNavigationBar; // 导航栏，默认 YES
@property (nonatomic, assign) BOOL excludeTabBar;        // TabBar，默认 YES
@property (nonatomic, assign) BOOL excludeInputBar;      // 输入框 / 键盘附件，默认 YES
@property (nonatomic, assign) BOOL excludeSystemMessages;// 系统提示（时间、撤回、加入群聊），默认 YES
@property (nonatomic, assign) BOOL chatOnly;             // 只在聊天页，朋友圈 / 其他页不上，默认 YES

- (void)save;
- (void)resetToDefaults;

// 核心判断：这个气泡到底上不上玻璃？
// iv 是气泡底图，outgoing 是收发方向，cell 是所在 cell（可为 nil）。
- (BOOL)shouldApplyToBubbleImageView:(UIImageView *)iv
                           outgoing:(BOOL)outgoing
                               cell:(nullable UITableViewCell *)cell;

// 祖先链里有没有原生玻璃 / 导航栏 / TabBar / 输入框
+ (BOOL)isViewInsideNativeGlassOrChrome:(UIView *)view;
@end

NS_ASSUME_NONNULL_END
