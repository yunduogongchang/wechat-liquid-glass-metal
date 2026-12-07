# WeChatGlass Metal — 微信液态玻璃气泡插件（Metal 渲染引擎版）

越狱 iOS 插件（Theos / Logos，dylib 注入微信），**单独只做液态玻璃气泡**，不带主题盒子商店和其他功能。

这一版和上一版的区别：气泡不再只调苹果的 `UIGlassEffect`，而是**按主题盒子（ThemeBox 3.0.9）的渲染引擎同种方式**，自己写了一套 Metal 自定义渲染：

```
聊天背景 / 气泡后面的内容
  → WGBackdropCapture 截背景（TBBackdropView 的同种做法）
  → CVMetalTextureCache 转成 Metal 纹理
  → WGMetalGlassRenderer：MTLDevice + CommandQueue + Pipeline
  → LiquidGlass.metal：SDF 圆角 + 折射 + 色散 + 菲涅尔 + 眩光 + 着色
  → WGMetalGlassBubbleView（MTKView）画出来
  → WGMetalGlassFrameScheduler：CADisplayLink，只在需要时重绘
```

## 和 ThemeBox 渲染引擎的对应关系（架构同种，代码是我自己写的）

| ThemeBox 里的类 | 这一版里的对应物 | 作用 |
|---|---|---|
| `TBLiquidGlassConfiguration` | `WGMetalGlassConfiguration` | 渲染参数：折射率 1.5、厚度、色散、菲涅尔、眩光、圆角、着色、最多 16 个矩形 |
| `TBLiquidGlassRenderer` | `WGMetalGlassRenderer` | Metal 设备 / 命令队列 / Pipeline / 纹理缓存 / 编译 Shader |
| `TBLiquidGlassFrameScheduler` | `WGMetalGlassFrameScheduler` | CADisplayLink 调度，触摸采样、按时间裁剪、静止不重绘 |
| `TBBackdropView` / `captureBackdrop` | `WGBackdropCapture` | 截玻璃后面的背景，玻璃本身不参与截图 |
| `TBLiquidGlassView` / `TBLiquidLensView` | `WGMetalGlassBubbleView` | MTKView 气泡，触摸时眩光跟着手指走 |
| `UIGlassEffect`（它也引用了） | `WGGlassView` | Metal 不可用时的降级：iOS 26 用官方玻璃，以下用毛玻璃 |

注意：我只看了它二进制里的类名、方法名和 Uniform 字段名来确认架构，Shader 源码、实现代码都没有、也没抄——`LiquidGlass.metal` 是我自己从 SDF + 折射公式写的。Uniform 字段名和它一致，是为了参数语义对得上，不是复制代码。

核心是三件事：

1. **导入气泡盒子 / 主题盒子**：一个 `.wxtheme` 文件就是一个盒子，里面是主题 JSON + 可选的气泡图 / 聊天背景图（Base64 内嵌，不用再配 zip 解压库）。
2. **液态玻璃样式**：气泡走上面这套 Metal 渲染；设置页、悬浮按钮走苹果官方 Liquid Glass，iOS 26 用 `UIGlassEffect`，以下自动降级为 `UIVisualEffectView` 毛玻璃。
3. **换肤不改微信原逻辑**：只换气泡外观和聊天背景，不碰消息收发、撤回、红包等逻辑。

>  honest 边界，先说清楚：
> - 这是越狱插件，只能装在已越狱设备上，微信需从 App Store 正常安装后由插件注入；非越狱靠重签也能注入，但要自己处理签名和证书，本文不展开。
> - 微信内部类名每个版本都可能变，气泡 Hook 用的是**通用遍历 + 启发式识别**（见 `Tweak.xm` / `WGThemeApplier`），不是写死某个微信版本的私有类名，所以在不同微信版本上大概率能跑，但气泡识别效果需要在你的微信版本上实测微调。
> - Liquid Glass 是 iOS 26 的官方设计语言，`UIGlassEffect` 只在 iOS 26+ 存在，编译要用 Xcode 26 SDK；iOS 18/25 的机器会走毛玻璃降级，不会崩。
> - 改微信外观可能违反微信用户协议，有封号风险，只建议自用、不要在工作号 / 大号上试。

## 目录结构

```
WeChatGlass/
├── control                  # deb 包信息
├── Makefile                 # Theos 编译
├── WeChatGlass.plist        # 注入过滤：只进 com.tencent.xin
├── Tweak.xm                 # 入口：悬浮按钮 + 气泡应用 Hook
├── WGTheme.h / WGTheme.m    # 主题模型 + 主题盒子 JSON 解析
├── WGThemeManager.h / .m    # 主题存储、当前主题、导入/导出
├── WGImporter.h / .m        # 文件选择器导入 .wxtheme / .json
├── WGGlassView.h / .m       # 液态玻璃视图（UIKit，iOS 26 / 降级）
├── LiquidGlass.metal        # Metal Shader：SDF 圆角 + 折射 + 色散 + 菲涅尔 + 眩光
├── WGMetalGlassConfiguration.h / .m  # 渲染参数（Uniforms）
├── WGMetalGlassRenderer.h / .m       # Metal 渲染器
├── WGMetalGlassFrameScheduler.h / .m # 帧调度器
├── WGBackdropCapture.h / .m          # 背景捕获
├── WGMetalGlassBubbleView.h / .m     # Metal 玻璃气泡视图（MTKView）
├── WGSettingsViewController.h / .m  # 设置页：导入、列表、应用、预览
├── themes/
│   └── liquid-ocean.wxtheme # 示例盒子：液态海洋（纯玻璃，无图片）
└── PreviewApp/
    └── WGPreview.swift      # 不用越狱也能看效果的 SwiftUI 预览
```

## 主题盒子格式（.wxtheme）

就是一个 JSON 文件，后缀改成 `.wxtheme`，发给别人、从“文件”App 打开就能导入。

```json
{
  "format": "wechat-glass-theme",
  "version": 1,
  "name": "液态海洋",
  "author": "老大",
  "kind": "bubble",
  "bubble": {
    "incoming":  { "tint": "#7DD3FC", "tintAlpha": 0.35, "glassStyle": "regular", "cornerRadius": 18, "textColor": "#0F172A" },
    "outgoing":  { "tint": "#34D399", "tintAlpha": 0.35, "glassStyle": "regular", "cornerRadius": 18, "textColor": "#0F172A" },
    "useGlass": true
  },
  "theme": {
    "chatBackgroundColor": "#0F172A",
    "navigationTint": "#7DD3FC"
  },
  "images": {
    "bubble_incoming": "data:image/png;base64,....（可选）",
    "bubble_outgoing": "data:image/png;base64,....（可选）",
    "chatBackground": "data:image/png;base64,....（可选）"
  }
}
```

- `kind`：`bubble` 只换气泡，`theme` 连聊天背景一起换。
- `images` 全是可选的：不填图就是纯液态玻璃气泡，填了图就用图做气泡底、玻璃做上层。
- `glassStyle`：`regular` / `clear`，对应苹果的两种玻璃。

## 编译安装

```bash
# 1. 装 Theos（macOS / Linux 都行，见 theos.dev）
export THEOS=/opt/theos

# 2. 编译打包
cd WeChatGlass
make package

# 3. 得到 WeChatGlass_1.0.0_iphoneos-arm.deb
# 传到越狱手机，用 Sileo / Zebra 安装，或：
dpkg -i WeChatGlass_1.0.0_iphoneos-arm.deb
# 注销 / 重启微信即可
```

编译要求：Xcode 26 SDK（为了 `UIGlassEffect`），`THEOS_PACKAGE_SCHEME=rootless`，目标 iOS 15+（玻璃部分运行时判断）。

## 使用

1. 打开微信，右下角会出现一个玻璃悬浮球，点开就是设置页。
2. 点“导入盒子”，从“文件”选一个 `.wxtheme` / `.json`，会出现在列表里。
3. 点一个盒子 → “应用”，聊天页的气泡立刻换成玻璃样式；再点另一个盒子可以随时切换。
4. 不想要了：设置页点“恢复默认”，或直接删掉盒子。

气泡盒子和主题盒子可以混着装，列表里会标 `气泡` / `主题`。

## 液态玻璃是怎么调用的

UIKit 里玻璃是一个 *Effect*，不是一个 View 子类：`UIGlassEffect` 是 `UIVisualEffect`，宿主是普通的 `UIVisualEffectView`，内容要加到 `contentView` 里，不要直接加到 effectView 上。

```objc
if (@available(iOS 26.0, *)) {
    UIGlassEffect *effect = [[UIGlassEffect alloc] init]; // 无参初始化，之后再配属性
    effect.tintColor = [UIColor systemBlueColor];
    effect.isInteractive = YES;
    UIVisualEffectView *v = [[UIVisualEffectView alloc] initWithEffect:effect];
    [v.contentView addSubview:label]; // 不是 [v addSubview:label]
} else {
    UIVisualEffectView *v = [[UIVisualEffectView alloc]
        initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
}
```

SwiftUI 里更简单：`.glassEffect()`，默认就是 regular + 胶囊形；要着色 / 圆角就写 `.glassEffect(.regular.tint(.blue).interactive(), in: .rect(cornerRadius: 18))`。多个玻璃放一起时包一层 `GlassEffectContainer`，性能和变形效果都更好。

本项目里这些都封装在 `WGGlassView`（UIKit）和 `PreviewApp/WGPreview.swift`（SwiftUI）里，改样式只改这两个地方。

## 实测微调（重要）

如果在你的微信版本上气泡没换上，大概率是识别规则要调，改 `WGThemeApplier.m` 里的两个地方：

1. `+isLikelyBubbleImageView:`：现在认的是“可拉伸图片 + 宽高比像气泡 + 旁边有文字 Label”的 UIImageView。
2. `+applyToCell:` 的遍历深度：默认只扫聊天 TableView 的 cell，不扫整个 window，省性能。

调的时候开 FLEX / Reveal 看一眼聊天页气泡 UIImageView 的类名和 frame，再把判断条件放宽或收紧。不要直接写死类名去 Hook，微信一更新就全崩。

## 免责

本项目只做本地外观定制，不读取、不上传聊天内容，不做抢红包、不防撤回、不改步数。自己承担越狱和微信风控风险。

## 细致分类 · 防打架（新增）

主题盒子只有一个总开关，开了就全量上玻璃，会和微信原生液态玻璃打架。
这一版在设置页加了一个分区，默认就是防打架的：

- 总开关 / 对方气泡 / 自己气泡：分开开
- 只给文字气泡：图片、语音、视频气泡不上玻璃
- 跳过已有原生玻璃的地方：祖先链里有 `UIGlassEffect` / 玻璃视图就跳过
- 跳过导航栏 / TabBar / 输入框：微信原生玻璃的区域一律不动
- 跳过系统消息：时间、撤回、加入群聊那种居中提示不上
- 只在聊天页生效：朋友圈和其他页不上

实现在 `WGGlassScope.h/.m`，判断在 `Tweak.xm` 的 `replaceBubbleImageView:` 里，
先过 Scope 这一关，不过就直接跳过，不盖玻璃。
