// WGMetalGlassRenderer.m
#import "WGMetalGlassRenderer.h"
#import <MetalKit/MetalKit.h>

// 注意：这里内嵌的 Shader 源码和 LiquidGlass.metal 是同一份，
// 改 Shader 时两边都要改。内嵌是为了在 Theos 插件里不用带 .metallib 文件。
NSString *const WGMetalGlassShaderSource = @
"#include <metal_stdlib>\n"
"using namespace metal;\n"
"struct LiquidGlassUniforms { float2 resolution; float contentsScale; float2 touchPoint; float shapeMergeSmoothness; float cornerRadius; float cornerRoundnessExponent; float4 materialTint; float glassThickness; float refractiveIndex; float dispersionStrength; float fresnelDistanceRange; float fresnelIntensity; float fresnelEdgeSharpness; float glareDistanceRange; float glareAngleConvergence; float glareOppositeSideBias; float glareIntensity; float glareEdgeSharpness; float glareDirectionOffset; int rectangleCount; float4 rectangles[16]; float2 logicalResolution; float depthScale; float invGlassThickness; float invRefractiveIndex; float fresnelDepthScale; float glareDepthScale; float invResolutionY; float refractionScale; float4 sdfBounds; };\n"
"struct VertexOut { float4 position [[position]]; float2 texCoord; };\n"
"vertex VertexOut liquidGlassVertex(uint vid [[vertex_id]], constant float2 *positions [[buffer(0)]], constant float2 *texCoords [[buffer(1)]]) { VertexOut o; o.position = float4(positions[vid], 0, 1); o.texCoord = texCoords[vid]; return o; }\n"
"float sdRoundBox(float2 p, float2 b, float r) { float2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }\n"
"fragment float4 liquidGlassFragment(VertexOut in [[stage_in]], texture2d<float> backdrop [[texture(0)]], constant LiquidGlassUniforms &u [[buffer(0)]]) { constexpr sampler s(address::clamp_to_edge, filter::linear); float2 uv = in.texCoord * u.resolution; float2 center = u.sdfBounds.xy + u.sdfBounds.zw * 0.5; float2 halfSize = u.sdfBounds.zw * 0.5; float2 p = uv - center; float d = sdRoundBox(p, halfSize, u.cornerRadius); if (d > 1.0) discard_fragment(); float e = 1.0; float dx = sdRoundBox(p + float2(e, 0), halfSize, u.cornerRadius) - d; float dy = sdRoundBox(p + float2(0, e), halfSize, u.cornerRadius) - d; float2 normal = normalize(float2(dx, dy) + float2(1e-4)); float edge = 1.0 - smoothstep(0.0, u.fresnelDistanceRange, abs(d)); float2 refractOffset = normal * u.refractionScale * edge; float disp = u.dispersionStrength * u.refractionScale * edge; float r = backdrop.sample(s, (uv + refractOffset + normal * disp) / u.resolution).r; float g = backdrop.sample(s, (uv + refractOffset) / u.resolution).g; float b = backdrop.sample(s, (uv + refractOffset - normal * disp) / u.resolution).b; float a = backdrop.sample(s, (uv + refractOffset) / u.resolution).a; float3 color = float3(r, g, b); float fresnel = pow(edge, u.fresnelEdgeSharpness) * u.fresnelIntensity; color += float3(fresnel); float2 toTouch = normalize(u.touchPoint - uv + float2(1e-4)); float glare = pow(max(dot(normal, toTouch), 0.0), u.glareAngleConvergence) * u.glareIntensity * edge; color += float3(glare); color = mix(color, u.materialTint.rgb, u.materialTint.a * 0.5); float alpha = 1.0 - smoothstep(0.0, 1.0, d); return float4(color, alpha * max(a, 0.92)); }\n";

@interface WGMetalGlassRenderer ()
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, strong) id<MTLCommandQueue> commandQueue;
@property (nonatomic, strong) id<MTLRenderPipelineState> pipelineState;
@property (nonatomic, assign) CVMetalTextureCacheRef textureCache;
@end

@implementation WGMetalGlassRenderer

+ (instancetype)shared {
    static WGMetalGlassRenderer *s; static dispatch_once_t t;
    dispatch_once(&t, ^{ s = [WGMetalGlassRenderer new]; [s setupMetal]; });
    return s;
}

- (void)setupMetal {
    _device = MTLCreateSystemDefaultDevice();
    if (!_device) return;
    _commandQueue = [_device newCommandQueue];
    CVMetalTextureCacheCreate(kCFAllocatorDefault, NULL, _device, NULL, &_textureCache);
    NSError *err = nil;
    id<MTLLibrary> lib = [_device newLibraryWithSource:WGMetalGlassShaderSource options:nil error:&err];
    if (!lib) { NSLog(@"[WeChatGlass] Metal Shader 编译失败: %@", err); return; }
    id<MTLFunction> vertex = [lib newFunctionWithName:@"liquidGlassVertex"];
    id<MTLFunction> fragment = [lib newFunctionWithName:@"liquidGlassFragment"];
    MTLRenderPipelineDescriptor *desc = [MTLRenderPipelineDescriptor new];
    desc.vertexFunction = vertex;
    desc.fragmentFunction = fragment;
    desc.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
    desc.colorAttachments[0].blendingEnabled = YES;
    desc.colorAttachments[0].sourceRGBBlendFactor = MTLBlendFactorSourceAlpha;
    desc.colorAttachments[0].destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    _pipelineState = [_device newRenderPipelineStateWithDescriptor:desc error:&err];
    if (!_pipelineState) NSLog(@"[WeChatGlass] Pipeline 创建失败: %@", err);
}

- (BOOL)available { return _device != nil && _pipelineState != nil; }

- (void)flushTextureCache { if (_textureCache) CVMetalTextureCacheFlush(_textureCache, 0); }

- (CVPixelBufferRef)pixelBufferFromImage:(UIImage *)image {
    if (!image) return NULL;
    NSDictionary *attrs = @{ (id)kCVPixelBufferCGImageCompatibilityKey: @YES,
                             (id)kCVPixelBufferMetalCompatibilityKey: @YES };
    CVPixelBufferRef px = NULL;
    CVReturn ret = CVPixelBufferCreate(kCFAllocatorDefault, image.size.width, image.size.height,
                                       kCVPixelFormatType_32BGRA, (__bridge CFDictionaryRef)attrs, &px);
    if (ret != kCVReturnSuccess) return NULL;
    CVPixelBufferLockBaseAddress(px, 0);
    CGContextRef ctx = CGBitmapContextCreate(CVPixelBufferGetBaseAddress(px),
        image.size.width, image.size.height, 8, CVPixelBufferGetBytesPerRow(px),
        CGColorSpaceCreateDeviceRGB(), kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    if (ctx) {
        CGContextDrawImage(ctx, CGRectMake(0, 0, image.size.width, image.size.height), image.CGImage);
        CGContextRelease(ctx);
    }
    CVPixelBufferUnlockBaseAddress(px, 0);
    return px; // 调用方负责 CVPixelBufferRelease
}

- (BOOL)renderBackdropPixelBuffer:(CVPixelBufferRef)pixelBuffer
                         uniforms:(WGMetalGlassUniforms)uniforms
                         drawable:(id<CAMetalDrawable>)drawable {
    if (!self.available || !pixelBuffer || !drawable) return NO;
    size_t w = CVPixelBufferGetWidth(pixelBuffer), h = CVPixelBufferGetHeight(pixelBuffer);
    CVMetalTextureRef metalTexture = NULL;
    CVReturn ret = CVMetalTextureCacheCreateTextureFromImage(kCFAllocatorDefault, _textureCache,
        pixelBuffer, NULL, MTLPixelFormatBGRA8Unorm, w, h, 0, &metalTexture);
    if (ret != kCVReturnSuccess) return NO;
    id<MTLTexture> bg = CVMetalTextureGetTexture(metalTexture);

    id<MTLCommandBuffer> cmd = [_commandQueue commandBuffer];
    MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
    pass.colorAttachments[0].texture = drawable.texture;
    pass.colorAttachments[0].loadAction = MTLLoadActionClear;
    pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0);
    pass.colorAttachments[0].storeAction = MTLStoreActionStore;
    id<MTLRenderCommandEncoder> enc = [cmd renderCommandEncoderWithDescriptor:pass];
    [enc setRenderPipelineState:_pipelineState];
    [enc setFragmentTexture:bg atIndex:0];
    [enc setFragmentBytes:&uniforms length:sizeof(uniforms) atIndex:0];
    // 全屏四边形：-1..1，纹理坐标 0..1
    static const float positions[8] = { -1, -1,  1, -1,  -1, 1,  1, 1 };
    static const float texCoords[8] = { 0, 1,  1, 1,  0, 0,  1, 0 };
    [enc setVertexBytes:positions length:sizeof(positions) atIndex:0];
    [enc setVertexBytes:texCoords length:sizeof(texCoords) atIndex:1];
    [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
    [enc endEncoding];
    [cmd presentDrawable:drawable];
    [cmd commit];
    CFRelease(metalTexture);
    return YES;
}

- (void)dealloc { if (_textureCache) CFRelease(_textureCache); }
@end
