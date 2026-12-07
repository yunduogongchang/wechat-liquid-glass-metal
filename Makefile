THEOS_PACKAGE_SCHEME = rootless
ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = WeChatGlass

WeChatGlass_FILES = Tweak.xm WGTheme.m WGThemeManager.m WGImporter.m WGGlassView.m WGSettingsViewController.m WGMetalGlassConfiguration.m WGMetalGlassRenderer.m WGMetalGlassFrameScheduler.m WGBackdropCapture.m WGMetalGlassBubbleView.m WGGlassScope.m
WeChatGlass_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-error=nonnull -Wno-error=nullability-completeness
WeChatGlass_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore UniformTypeIdentifiers Metal MetalKit CoreVideo

include $(THEOS_MAKE_PATH)/tweak.mk
