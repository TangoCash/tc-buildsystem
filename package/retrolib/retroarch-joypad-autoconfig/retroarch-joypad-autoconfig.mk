################################################################################
#
# retroarch-joypad-autoconfig
#
################################################################################

# the button layouts of known gamepads, as oe-alliance
# (meta-oe/recipes-emulators/retroarch/retroarch-joypad-autoconfig_git.bb);
# those of the udev joypad driver only, the one RetroArch uses here
RETROARCH_JOYPAD_AUTOCONFIG_VERSION = e889df929e9e4e3c21862c8ae062e60cabf451f5
RETROARCH_JOYPAD_AUTOCONFIG_DIR = retroarch-joypad-autoconfig-$(RETROARCH_JOYPAD_AUTOCONFIG_VERSION)
RETROARCH_JOYPAD_AUTOCONFIG_SOURCE = retroarch-joypad-autoconfig-$(RETROARCH_JOYPAD_AUTOCONFIG_VERSION).tar.gz
RETROARCH_JOYPAD_AUTOCONFIG_SITE = $(call github,libretro,retroarch-joypad-autoconfig,$(RETROARCH_JOYPAD_AUTOCONFIG_VERSION))

define RETROARCH_JOYPAD_AUTOCONFIG_INSTALL_FILES
	$(INSTALL) -d $(TARGET_DIR)$(RETROLIB_DATA_DIR)/autoconfig/udev
	$(INSTALL_DATA) -t $(TARGET_DIR)$(RETROLIB_DATA_DIR)/autoconfig/udev $(PKG_BUILD_DIR)/udev/*.cfg
endef
RETROARCH_JOYPAD_AUTOCONFIG_INDIVIDUAL_HOOKS += RETROARCH_JOYPAD_AUTOCONFIG_INSTALL_FILES

retroarch-joypad-autoconfig: | $(TARGET_DIR)
	$(call individual-package)
