################################################################################
#
# libretro-fceumm
#
################################################################################

# as oe-alliance (meta-oe/recipes-emulators/libretro/libretro-fceumm_git.bb)
LIBRETRO_FCEUMM_VERSION = 7a542dab1e87679921962a9f056186eca425c0c2
LIBRETRO_FCEUMM_DIR = libretro-fceumm-$(LIBRETRO_FCEUMM_VERSION)
LIBRETRO_FCEUMM_SOURCE = libretro-fceumm-$(LIBRETRO_FCEUMM_VERSION).tar.gz
LIBRETRO_FCEUMM_SITE = $(call github,libretro,libretro-fceumm,$(LIBRETRO_FCEUMM_VERSION))

LIBRETRO_FCEUMM_CORE = fceumm_libretro.so

LIBRETRO_FCEUMM_MAKE_ENV = $(RETROLIB_CORE_MAKE_ENV)
LIBRETRO_FCEUMM_MAKE_OPTS = $(RETROLIB_CORE_MAKE_OPTS)

LIBRETRO_FCEUMM_INSTALL_CMDS = $(RETROLIB_CORE_INSTALL_CMDS)

libretro-fceumm: | $(TARGET_DIR)
	$(call generic-package)
