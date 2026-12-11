TARGET := iphone:clang:latest:16.0
INSTALL_TARGET_PROCESSES = SpringBoard
THEOS_PACKAGE_SCHEME = roothide
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = CC26Control

CC26Control_FILES = Tweak.x CC26LayoutManager.m CC26LiquidGlass.m CC26EditOverlay.m
CC26Control_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable
CC26Control_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore
CC26Control_PRIVATE_FRAMEWORKS = ControlCenterUI ControlCenterUIKit ControlCenterServices SpringBoardServices
CC26Control_LIBRARIES = roothide

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += CC26Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
