// LiquidGlass.metal — 液态玻璃 Metal Shader（我自己写的，别和 ThemeBox 的 Shader 混淆）
//
// 思路和 ThemeBox 的渲染引擎同种方式：
//   背景图（Backdrop）-> Metal 纹理 -> Fragment Shader 做
//   SDF 圆角矩形 + 折射 + 色散 + 菲涅尔边缘光 + 眩光 + 着色
// Uniforms 结构见 WGMetalGlassConfiguration.h，必须一一对应。
#include <metal_stdlib>
using namespace metal;

struct LiquidGlassUniforms {
    float2 resolution;
    float contentsScale;
    float2 touchPoint;
    float shapeMergeSmoothness;
    float cornerRadius;
    float cornerRoundnessExponent;
    float4 materialTint;
    float glassThickness;
    float refractiveIndex;
    float dispersionStrength;
    float fresnelDistanceRange;
    float fresnelIntensity;
    float fresnelEdgeSharpness;
    float glareDistanceRange;
    float glareAngleConvergence;
    float glareOppositeSideBias;
    float glareIntensity;
    float glareEdgeSharpness;
    float glareDirectionOffset;
    int rectangleCount;
    float4 rectangles[16];
    float2 logicalResolution;
    float depthScale;
    float invGlassThickness;
    float invRefractiveIndex;
    float fresnelDepthScale;
    float glareDepthScale;
    float invResolutionY;
    float refractionScale;
    float4 sdfBounds;
};

struct VertexOut {
    float4 position [[position]];
    float2 texCoord;
};

vertex VertexOut liquidGlassVertex(uint vid [[vertex_id]],
                                   constant float2 *positions [[buffer(0)]],
                                   constant float2 *texCoords [[buffer(1)]]) {
    VertexOut out;
    out.position = float4(positions[vid], 0.0, 1.0);
    out.texCoord = texCoords[vid];
    return out;
}

// 圆角矩形的有向距离场（SDF）：<0 在里面，=0 在边上，>0 在外面
float sdRoundBox(float2 p, float2 b, float r) {
    float2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

fragment float4 liquidGlassFragment(VertexOut in [[stage_in]],
                                    texture2d<float> backdrop [[texture(0)]],
                                    constant LiquidGlassUniforms &u [[buffer(0)]]) {
    constexpr sampler s(address::clamp_to_edge, filter::linear);
    float2 uv = in.texCoord * u.resolution; // 像素坐标

    // 主矩形的 SDF
    float2 center = u.sdfBounds.xy + u.sdfBounds.zw * 0.5;
    float2 halfSize = u.sdfBounds.zw * 0.5;
    float2 p = uv - center;
    float d = sdRoundBox(p, halfSize, u.cornerRadius);
    if (d > 1.0) discard_fragment(); // 矩形外面不画，留透明

    // SDF 梯度 = 表面法线（有限差分）
    float e = 1.0;
    float dx = sdRoundBox(p + float2(e, 0), halfSize, u.cornerRadius) - d;
    float dy = sdRoundBox(p + float2(0, e), halfSize, u.cornerRadius) - d;
    float2 normal = normalize(float2(dx, dy) + float2(1e-4));

    // 边缘越靠近，折射越强；中间几乎不折射
    float edge = 1.0 - smoothstep(0.0, u.fresnelDistanceRange, abs(d));
    float2 refractOffset = normal * u.refractionScale * edge;

    // 色散：R / G / B 用略微不同的折射偏移采样，边缘会出现彩虹边
    float disp = u.dispersionStrength * u.refractionScale * edge;
    float r = backdrop.sample(s, (uv + refractOffset + normal * disp) / u.resolution).r;
    float g = backdrop.sample(s, (uv + refractOffset) / u.resolution).g;
    float b = backdrop.sample(s, (uv + refractOffset - normal * disp) / u.resolution).b;
    float a = backdrop.sample(s, (uv + refractOffset) / u.resolution).a;
    float3 color = float3(r, g, b);

    // 菲涅尔：边缘更亮，像玻璃边
    float fresnel = pow(edge, u.fresnelEdgeSharpness) * u.fresnelIntensity;
    color += float3(fresnel);

    // 眩光：以触摸点为光源方向，斜着扫过玻璃
    float2 toTouch = normalize(u.touchPoint - uv + float2(1e-4));
    float glare = pow(max(dot(normal, toTouch), 0.0), u.glareAngleConvergence)
                  * u.glareIntensity * edge;
    color += float3(glare);

    // 着色 + 边缘抗锯齿
    color = mix(color, u.materialTint.rgb, u.materialTint.a * 0.5);
    float alpha = 1.0 - smoothstep(0.0, 1.0, d);
    return float4(color, alpha * max(a, 0.92));
}
