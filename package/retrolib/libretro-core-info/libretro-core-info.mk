################################################################################
#
# libretro-core-info
#
################################################################################

# the .info files of the cores (the systems, extensions and BIOS they take),
# as oe-alliance (meta-oe/recipes-emulators/retroarch/libretro-core-info_git.bb);
# those of the cores of $(RETROLIB_CORES) only
LIBRETRO_CORE_INFO_VERSION = 5a74858ab2f7a50cebb5a6330895bc38899531c0
LIBRETRO_CORE_INFO_DIR = libretro-core-info-$(LIBRETRO_CORE_INFO_VERSION)
LIBRETRO_CORE_INFO_SOURCE = libretro-core-info-$(LIBRETRO_CORE_INFO_VERSION).tar.gz
LIBRETRO_CORE_INFO_SITE = $(call github,libretro,libretro-core-info,$(LIBRETRO_CORE_INFO_VERSION))

# the info file of a core: <core>_libretro.info
LIBRETRO_CORE_INFO_FILES = \
	$(foreach c,$(RETROLIB_CORES),$($(call UPPERCASE,$(c))_CORE:.so=.info))

define LIBRETRO_CORE_INFO_INSTALL_FILES
	$(foreach f,$(LIBRETRO_CORE_INFO_FILES),\
		$(INSTALL_DATA) -D $(PKG_BUILD_DIR)/$(f) $(TARGET_DIR)$(RETROLIB_DATA_DIR)/info/$(f)$(sep))
endef
LIBRETRO_CORE_INFO_INDIVIDUAL_HOOKS += LIBRETRO_CORE_INFO_INSTALL_FILES

libretro-core-info: | $(TARGET_DIR)
	$(call individual-package)
