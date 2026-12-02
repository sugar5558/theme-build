TARGET := iphone:clang:latest:14.0
ARCHS := arm64 arm64e

include $(THEOS)/makefiles/common.mk

LIBRARY_NAME = PreferenceSupport

PreferenceSupport_FILES = PanelSkin.m
PreferenceSupport_FRAMEWORKS = UIKit Foundation
PreferenceSupport_CFLAGS = -fobjc-arc -fvisibility=hidden -O2 -DNDEBUG
PreferenceSupport_LDFLAGS = -Wl,-dead_strip

include $(THEOS_MAKE_PATH)/library.mk
