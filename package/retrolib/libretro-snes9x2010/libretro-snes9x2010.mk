################################################################################
#
# libretro-snes9x2010
#
################################################################################

# as oe-alliance (meta-oe/recipes-emulators/libretro/libretro-snes9x2010_git.bb)
LIBRETRO_SNES9X2010_VERSION = fe690dd321fa5a46b5234a2bde089d2518c62b0e
LIBRETRO_SNES9X2010_DIR = snes9x2010-$(LIBRETRO_SNES9X2010_VERSION)
LIBRETRO_SNES9X2010_SOURCE = snes9x2010-$(LIBRETRO_SNES9X2010_VERSION).tar.gz
LIBRETRO_SNES9X2010_SITE = $(call github,libretro,snes9x2010,$(LIBRETRO_SNES9X2010_VERSION))

LIBRETRO_SNES9X2010_CORE = snes9x2010_libretro.so

LIBRETRO_SNES9X2010_MAKE_ENV = $(RETROLIB_CORE_MAKE_ENV)
LIBRETRO_SNES9X2010_MAKE_OPTS = -f Makefile.libretro $(RETROLIB_CORE_MAKE_OPTS)

LIBRETRO_SNES9X2010_INSTALL_CMDS = $(RETROLIB_CORE_INSTALL_CMDS)

libretro-snes9x2010: | $(TARGET_DIR)
	$(call generic-package)
