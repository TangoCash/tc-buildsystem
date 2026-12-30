################################################################################
#
# retrolib - RetroArch with libretro cores
#
################################################################################

# RetroArch and its cores as oe-alliance's RetroGaming
# (meta-oe/recipes-emulators/retroarch, .../libretro). One build for all
# armboxes: RetroArch chooses the GL platform of the box at run time
# (retroarch/patches/0001-gfx-stb-context.patch), the cores have no GL.
RETROLIB_VERSION = virtual

# where the cores go (libretro_directory), and RetroArch's data: core info,
# joypad configurations
RETROLIB_CORES_DIR = $(libdir)/libretro
RETROLIB_DATA_DIR = $(datadir)/libretro

# the cores 'make retrolib' builds
RETROLIB_CORES = \
	libretro-fceumm \
	libretro-snes9x2010 \
	libretro-genesis-plus-gx \
	libretro-mgba

# a core's <name>_libretro.so: $(PKG)_CORE, from $(PKG)_CORE_DIR of its
# build (its top directory by default)
define RETROLIB_CORE_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(PKG_BUILD_DIR)/$(if $($(PKG)_CORE_DIR),$($(PKG)_CORE_DIR)/)$($(PKG)_CORE) \
		$(TARGET_DIR)$(RETROLIB_CORES_DIR)/$($(PKG)_CORE)
endef

# make of a core's libretro makefile, for the target (as oe-alliance's
# oe_runmake platform=unix)
RETROLIB_CORE_MAKE_ENV = \
	$(TARGET_CONFIGURE_ENV)

RETROLIB_CORE_MAKE_OPTS = \
	platform=unix

# their add-ons: for all armboxes (no GL), as retroarch's
RETROLIB_IPK_PACKAGES = libretro-core-info retroarch-joypad-autoconfig $(RETROLIB_CORES)
$(foreach p,$(RETROLIB_IPK_PACKAGES),$(eval $(call UPPERCASE,$(p))_IPK_GROUP = BOXTYPE))

include $(sort $(wildcard package/retrolib/*/*.mk))

RETROLIB_DEPENDENCIES = \
	retroarch \
	libretro-core-info \
	retroarch-joypad-autoconfig \
	$(RETROLIB_CORES)

retrolib: | $(TARGET_DIR)
	$(call virtual-package)
