// WGMetalGlassRenderer.h — Metal 渲染器
// 对应 ThemeBox 的 TBLiquidGlassRenderer：
//   MTLDevice + MTLCommandQueue + MTLRenderPipelineState
//   + CVMetalTextureCache（背景图 -> Metal 纹理）
//   + 编译 Shader 库（newShaderLibraryWithDevice: 的同种做法，
//     这里用内嵌的 LiquidGlass.metal 源码字符串编译，不依赖外部 .metallib）
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <CoreVideo/CoreVideo.h>
#import "WGMetalGlassConfiguration.h"

NS_ASSUME_NONNULL_BEGIN

@interface WGMetalGlassRenderer : NSObject
@property (nonatomic, strong, readonly, nullable) id<MTLDevice> device;
@property (nonatomic, assign, readonly) BOOL available; // Metal 不可用时走 UIGlassEffect 降级

+ (instancetype)shared;

// 把一张背景图（CVPixelBuffer）+ Uniforms 画到 drawable 上。
// 返回 NO 表示这帧没画成，调用方应保留上一帧。
- (BOOL)renderBackdropPixelBuffer:(CVPixelBufferRef)pixelBuffer
                         uniforms:(WGMetalGlassUniforms)uniforms
                         drawable:(id<CAMetalDrawable>)drawable;

// UIImage -> CVPixelBuffer（给 Backdrop 捕获用）
- (nullable CVPixelBufferRef)pixelBufferFromImage:(UIImage *)image;
- (void)flushTextureCache;
@end

// LiquidGlass.metal 的源码，由 WGMetalGlassRenderer.m 内嵌编译。
extern NSString *const WGMetalGlassShaderSource;

NS_ASSUME_NONNULL_END
