################################################################################
#
# libretro-genesis-plus-gx
#
################################################################################

# as oe-alliance (meta-oe/recipes-emulators/libretro/libretro-genesis-plus-gx_git.bb)
LIBRETRO_GENESIS_PLUS_GX_VERSION = 58c341487e5bfcf979ea68413c7987633adb0c56
LIBRETRO_GENESIS_PLUS_GX_DIR = Genesis-Plus-GX-$(LIBRETRO_GENESIS_PLUS_GX_VERSION)
LIBRETRO_GENESIS_PLUS_GX_SOURCE = Genesis-Plus-GX-$(LIBRETRO_GENESIS_PLUS_GX_VERSION).tar.gz
LIBRETRO_GENESIS_PLUS_GX_SITE = $(call github,libretro,Genesis-Plus-GX,$(LIBRETRO_GENESIS_PLUS_GX_VERSION))

LIBRETRO_GENESIS_PLUS_GX_CORE = genesis_plus_gx_libretro.so

LIBRETRO_GENESIS_PLUS_GX_MAKE_ENV = $(RETROLIB_CORE_MAKE_ENV)
LIBRETRO_GENESIS_PLUS_GX_MAKE_OPTS = -f Makefile.libretro $(RETROLIB_CORE_MAKE_OPTS)

LIBRETRO_GENESIS_PLUS_GX_INSTALL_CMDS = $(RETROLIB_CORE_INSTALL_CMDS)

libretro-genesis-plus-gx: | $(TARGET_DIR)
	$(call generic-package)
