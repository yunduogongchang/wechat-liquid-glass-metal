// WGMetalGlassConfiguration.h — 液态玻璃渲染参数
// 对应 ThemeBox 渲染引擎的 Uniform 结构（从二进制里看到的字段名，
// 都是通用光学参数：折射率、厚度、色散、菲涅尔、眩光、圆角……）：
// resolution / cornerRadius / materialTint / glassThickness /
// refractiveIndex / dispersionStrength / fresnel* / glare* /
// rectangleCount / rectangles[16] / refractionScale / sdfBounds
// 这里是我自己写的同名同义参数，不是抄它的代码，Shader 也是我自己写的。
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <simd/simd.h>

NS_ASSUME_NONNULL_BEGIN

// 最多同时融合 16 个玻璃矩形，和 ThemeBox 的 #MaxLiquidGlassRectangles 一致。
#define WGMaxLiquidGlassRectangles 16

// 必须和 LiquidGlass.metal 里的 LiquidGlassUniforms 字段顺序 / 类型一一对应，
// 改一边就要改另一边，否则 Metal 读到的参数全错。
typedef struct {
    vector_float2 resolution;            // 渲染分辨率（像素）
    float contentsScale;                 // 屏幕 scale
    vector_float2 touchPoint;            // 触摸点（用于眩光 / 交互）
    float shapeMergeSmoothness;          // 多矩形融合平滑度
    float cornerRadius;                  // 圆角
    float cornerRoundnessExponent;       // 圆角指数（超椭圆程度）
    vector_float4 materialTint;          // 着色 rgba
    float glassThickness;                // 玻璃厚度
    float refractiveIndex;               // 折射率，1.5 ≈ 真玻璃
    float dispersionStrength;            // 色散强度（RGB 分离）
    float fresnelDistanceRange;
    float fresnelIntensity;
    float fresnelEdgeSharpness;
    float glareDistanceRange;
    float glareAngleConvergence;
    float glareOppositeSideBias;
    float glareIntensity;
    float glareEdgeSharpness;
    float glareDirectionOffset;
    int   rectangleCount;                // 实际矩形数 0~16
    vector_float4 rectangles[WGMaxLiquidGlassRectangles]; // 每个：x, y, w, h
    vector_float2 logicalResolution;     // 逻辑分辨率（点）
    float depthScale;
    float invGlassThickness;             // 1 / glassThickness，预计算
    float invRefractiveIndex;            // 1 / refractiveIndex
    float fresnelDepthScale;
    float glareDepthScale;
    float invResolutionY;                // 1 / resolution.y
    float refractionScale;
    vector_float4 sdfBounds;             // 主矩形的 SDF 包围盒：x, y, w, h
} WGMetalGlassUniforms;

@interface WGMetalGlassConfiguration : NSObject <NSCopying>
@property (nonatomic, assign) CGFloat cornerRadius;          // 默认 18
@property (nonatomic, assign) CGFloat cornerRoundnessExponent; // 默认 2.0
@property (nonatomic, strong) UIColor *tintColor;            // 默认 systemBlue
@property (nonatomic, assign) CGFloat tintAlpha;             // 默认 0.35
@property (nonatomic, assign) CGFloat glassThickness;        // 默认 12
@property (nonatomic, assign) CGFloat refractiveIndex;       // 默认 1.5
@property (nonatomic, assign) CGFloat dispersionStrength;    // 默认 0.06
@property (nonatomic, assign) CGFloat fresnelIntensity;      // 默认 0.35
@property (nonatomic, assign) CGFloat glareIntensity;        // 默认 0.25
@property (nonatomic, assign) BOOL darkMode;                 // 深色模式
@property (nonatomic, assign) NSInteger liquidGlassType;     // 0 regular / 1 clear

+ (instancetype)defaultConfiguration;
+ (instancetype)configurationWithTint:(UIColor *)tint alpha:(CGFloat)alpha cornerRadius:(CGFloat)radius;

// 把配置 + 当前尺寸 / 触摸点，填成一个能直接塞进 Metal Buffer 的 Uniforms。
- (WGMetalGlassUniforms)uniformsForSize:(CGSize)size
                                  scale:(CGFloat)scale
                             touchPoint:(CGPoint)touchPoint;
@end

NS_ASSUME_NONNULL_END
