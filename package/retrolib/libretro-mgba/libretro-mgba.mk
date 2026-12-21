################################################################################
#
# libretro-mgba
#
################################################################################

# as oe-alliance (meta-oe/recipes-emulators/libretro/libretro-mgba_git.bb):
# the libretro core only, no frontends, GL or optional libraries
LIBRETRO_MGBA_VERSION = 7a12d6d4b9acb14c0ae62c9166b6a2f3d08007f6
LIBRETRO_MGBA_DIR = mgba-$(LIBRETRO_MGBA_VERSION)
LIBRETRO_MGBA_SOURCE = mgba-$(LIBRETRO_MGBA_VERSION).tar.gz
LIBRETRO_MGBA_SITE = $(call github,libretro,mgba,$(LIBRETRO_MGBA_VERSION))

LIBRETRO_MGBA_DEPENDENCIES = zlib

LIBRETRO_MGBA_CONF_OPTS = \
	-DBUILD_LIBRETRO=ON \
	-DBUILD_QT=OFF \
	-DBUILD_SDL=OFF \
	-DBUILD_GL=OFF \
	-DBUILD_GLES2=OFF \
	-DBUILD_GLES3=OFF \
	-DUSE_DISCORD_RPC=OFF \
	-DUSE_EDITLINE=OFF \
	-DUSE_EPOXY=OFF \
	-DUSE_FFMPEG=OFF \
	-DUSE_LIBZIP=OFF \
	-DUSE_JSON_C=OFF \
	-DUSE_LUA=OFF \
	-DUSE_MINIZIP=OFF \
	-DUSE_PNG=OFF \
	-DUSE_SQLITE3=OFF \
	-DUSE_ZLIB=ON

LIBRETRO_MGBA_CORE = mgba_libretro.so
LIBRETRO_MGBA_CORE_DIR = build

LIBRETRO_MGBA_INSTALL_CMDS = $(RETROLIB_CORE_INSTALL_CMDS)

libretro-mgba: | $(TARGET_DIR)
	$(call cmake-package)
