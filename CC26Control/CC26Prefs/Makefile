THEOS_PACKAGE_SCHEME = roothide
ARCHS = arm64 arm64e
TARGET := iphone:clang:latest:16.0

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = CC26Prefs

CC26Prefs_FILES = CC26RootListController.m
CC26Prefs_FRAMEWORKS = UIKit Foundation
CC26Prefs_LIBRARIES = roothide
CC26Prefs_LDFLAGS = -Wl,-undefined,dynamic_lookup
CC26Prefs_INSTALL_PATH = /Library/PreferenceBundles
CC26Prefs_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/bundle.mk
