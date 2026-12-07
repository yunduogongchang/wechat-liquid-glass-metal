// WGMetalGlassConfiguration.m
#import "WGMetalGlassConfiguration.h"

@implementation WGMetalGlassConfiguration

+ (instancetype)defaultConfiguration {
    WGMetalGlassConfiguration *c = [WGMetalGlassConfiguration new];
    c.cornerRadius = 18;
    c.cornerRoundnessExponent = 2.0;
    c.tintColor = [UIColor systemBlueColor];
    c.tintAlpha = 0.35;
    c.glassThickness = 12;
    c.refractiveIndex = 1.5;
    c.dispersionStrength = 0.06;
    c.fresnelIntensity = 0.35;
    c.glareIntensity = 0.25;
    c.darkMode = NO;
    c.liquidGlassType = 0;
    return c;
}

+ (instancetype)configurationWithTint:(UIColor *)tint alpha:(CGFloat)alpha cornerRadius:(CGFloat)radius {
    WGMetalGlassConfiguration *c = [self defaultConfiguration];
    c.tintColor = tint ?: c.tintColor;
    c.tintAlpha = alpha;
    c.cornerRadius = radius;
    return c;
}

- (id)copyWithZone:(NSZone *)zone {
    WGMetalGlassConfiguration *c = [[[self class] allocWithZone:zone] init];
    c.cornerRadius = self.cornerRadius;
    c.cornerRoundnessExponent = self.cornerRoundnessExponent;
    c.tintColor = self.tintColor;
    c.tintAlpha = self.tintAlpha;
    c.glassThickness = self.glassThickness;
    c.refractiveIndex = self.refractiveIndex;
    c.dispersionStrength = self.dispersionStrength;
    c.fresnelIntensity = self.fresnelIntensity;
    c.glareIntensity = self.glareIntensity;
    c.darkMode = self.darkMode;
    c.liquidGlassType = self.liquidGlassType;
    return c;
}

- (WGMetalGlassUniforms)uniformsForSize:(CGSize)size scale:(CGFloat)scale touchPoint:(CGPoint)touchPoint {
    WGMetalGlassUniforms u;
    memset(&u, 0, sizeof(u));
    CGFloat r = 0, g = 0, b = 0, a = 1;
    [self.tintColor getRed:&r green:&g blue:&b alpha:&a];
    u.resolution = (vector_float2){ size.width * scale, size.height * scale };
    u.contentsScale = scale;
    u.touchPoint = (vector_float2){ touchPoint.x * scale, touchPoint.y * scale };
    u.shapeMergeSmoothness = 8.0;
    u.cornerRadius = self.cornerRadius * scale;
    u.cornerRoundnessExponent = self.cornerRoundnessExponent;
    u.materialTint = (vector_float4){ r, g, b, self.tintAlpha };
    u.glassThickness = self.glassThickness;
    u.refractiveIndex = self.refractiveIndex;
    u.dispersionStrength = self.dispersionStrength;
    u.fresnelDistanceRange = 24.0;
    u.fresnelIntensity = self.fresnelIntensity;
    u.fresnelEdgeSharpness = 2.0;
    u.glareDistanceRange = 60.0;
    u.glareAngleConvergence = 0.8;
    u.glareOppositeSideBias = 0.3;
    u.glareIntensity = self.glareIntensity;
    u.glareEdgeSharpness = 2.0;
    u.glareDirectionOffset = 0.0;
    u.rectangleCount = 1;
    u.rectangles[0] = (vector_float4){ 0, 0, size.width * scale, size.height * scale };
    u.logicalResolution = (vector_float2){ size.width, size.height };
    u.depthScale = 1.0;
    u.invGlassThickness = 1.0 / MAX(self.glassThickness, 0.001);
    u.invRefractiveIndex = 1.0 / MAX(self.refractiveIndex, 0.001);
    u.fresnelDepthScale = 1.0;
    u.glareDepthScale = 1.0;
    u.invResolutionY = 1.0 / MAX(u.resolution.y, 1);
    u.refractionScale = (1.0 - u.invRefractiveIndex) * self.glassThickness;
    u.sdfBounds = (vector_float4){ 0, 0, size.width * scale, size.height * scale };
    return u;
}

@end
