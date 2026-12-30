################################################################################
#
# retroarch
#
################################################################################

# as oe-alliance (meta-oe/recipes-emulators/retroarch/retroarch_1.22.2.bb,
# whose SRCREV is the tag v1.22.2): GLES2 on EGL, ALSA, udev input, RGUI.
# Its machine-selected GL contexts are one here, which picks the platform
# of the box at run time (patches/0001-gfx-stb-context.patch): one build
# for all armboxes. Not built in: zlib (the image's), the slang shader
# compilers (Vulkan's; GLES2 has GLSL), nor what configure finds in the
# tree on its own: libass (subtitles of FFmpeg, which is off), liblzma
# (xdelta soft patches), xkbcommon (keyboard layouts; it has no switch,
# HAVE_XKBCOMMON=no keeps it out).
RETROARCH_VERSION = 1.22.2
RETROARCH_DIR = RetroArch-$(RETROARCH_VERSION)
RETROARCH_SOURCE = retroarch-$(RETROARCH_VERSION).tar.gz
RETROARCH_SITE = $(call github,libretro,RetroArch,v$(RETROARCH_VERSION))

RETROARCH_DEPENDENCIES = alsa-lib libudev-zero libgles zlib

# the GL driver: not linked, RetroArch opens libEGL.so.1 and libGLESv2.so.2
# when it starts (patches/0002-gfx-stb-gl-at-run-time.patch, as libepoxy
# does for wpe-browser): links every armbox has to its driver (package/libgles,
# files/gl-links.sh); configure gets pkg-config files without libraries
RETROARCH_PC_DIR = $(PKG_BUILD_DIR)/stb-gl

define RETROARCH_GL_PC
	$(INSTALL) -d $(RETROARCH_PC_DIR)
	$(foreach pc,egl glesv2,\
		printf '%s\n' \
			'Name: $(pc)' \
			'Description: the GL driver of the box' \
			'Version: 2.0' \
			'Libs:' \
			'Cflags:' \
			> $(RETROARCH_PC_DIR)/$(pc).pc$(sep))
endef
RETROARCH_PRE_CONFIGURE_HOOKS += RETROARCH_GL_PC

RETROARCH_CONF_ENV = \
	$(TARGET_CONFIGURE_ENV) \
	CFLAGS="$(TARGET_CFLAGS) -DHAVE_STB_CTX" \
	PKG_CONF_PATH=$(PKG_CONFIG) \
	PKG_CONFIG_PATH="$(RETROARCH_PC_DIR):$(PKG_CONFIG_PATH)" \
	HAVE_XKBCOMMON=no

RETROARCH_CONF_OPTS = \
	--host=$(GNU_TARGET_NAME) \
	--prefix=$(prefix) \
	--bindir=$(bindir) \
	--sysconfdir=$(sysconfdir) \
	--enable-alsa \
	--enable-dylib \
	--enable-egl \
	--enable-mali_fbdev \
	--enable-neon \
	--enable-networking \
	--enable-networkgamepad \
	--enable-opengles \
	--enable-rgui \
	--enable-threads \
	--enable-thread_storage \
	--enable-udev \
	--enable-zlib \
	--disable-al \
	--disable-builtinzlib \
	--disable-glslang \
	--disable-slang \
	--disable-spirv_cross \
	--disable-bluetooth \
	--disable-dbus \
	--disable-discord \
	--disable-ffmpeg \
	--disable-freetype \
	--disable-gfx_widgets \
	--disable-hid \
	--disable-jack \
	--disable-kms \
	--disable-libusb \
	--disable-materialui \
	--disable-mpv \
	--disable-online_updater \
	--disable-opengl1 \
	--disable-opengl_core \
	--disable-oss \
	--disable-ozone \
	--disable-pipewire \
	--disable-pulse \
	--disable-qt \
	--disable-sdl \
	--disable-sdl2 \
	--disable-ssa \
	--disable-ssl \
	--disable-systemd \
	--disable-tinyalsa \
	--disable-update_assets \
	--disable-update_core_info \
	--disable-update_cores \
	--disable-v4l2 \
	--disable-vulkan \
	--disable-vulkan_display \
	--disable-wayland \
	--disable-x11 \
	--disable-xdelta \
	--disable-xmb \
	--with-assets_dir=$(RETROLIB_DATA_DIR)/assets \
	--with-core_info_dir=$(RETROLIB_DATA_DIR)/info

define RETROARCH_CONFIGURE_CMDS
	$(CD) $(PKG_BUILD_DIR); \
		$($(PKG)_CONF_ENV) ./configure $($(PKG)_CONF_OPTS)
endef

RETROARCH_MAKE_ENV = \
	$(TARGET_CONFIGURE_ENV)

RETROARCH_MAKE_OPTS = \
	NEED_CXX_LINKER=1

RETROARCH_MAKE_INSTALL_OPTS = \
	NEED_CXX_LINKER=1

# the box's configuration, the launcher and its neutrino plugin; not what
# the desktop gets (menu entry, icons, man pages), nor RetroArch's own
# configuration: the launcher writes one into the libretro directory
define RETROARCH_INSTALL_FILES
	rm -rf $(TARGET_datadir)/applications $(TARGET_datadir)/icons \
		$(TARGET_datadir)/metainfo $(TARGET_datadir)/pixmaps \
		$(TARGET_datadir)/man $(TARGET_datadir)/doc/retroarch \
		$(TARGET_sysconfdir)/retroarch.cfg $(TARGET_bindir)/retroarch-cg2glsl
	$(INSTALL_DATA) -D $(PKG_FILES_DIR)/retroarch.cfg $(TARGET_DIR)$(RETROLIB_DATA_DIR)/retroarch.cfg
	$(INSTALL_EXEC) -D $(PKG_FILES_DIR)/retroarch.sh $(TARGET_bindir)/retroarch.sh
	$(INSTALL_DATA) -D $(PKG_FILES_DIR)/retroarch.cfg.plugin \
		$(TARGET_datadir)/tuxbox/neutrino/plugins/retroarch.cfg
	ln -sf $(bindir)/retroarch.sh $(TARGET_datadir)/tuxbox/neutrino/plugins/retroarch.so
endef
RETROARCH_TARGET_FINALIZE_HOOKS += RETROARCH_INSTALL_FILES

# opkg: one add-on for all armboxes (NI_OPKG_GROUP_BOXTYPE), as RetroArch picks
# the GL platform at run time; it brings the cores of $(RETROLIB_CORES)
# and their data. Not the sonames it opens (libEGL.so.1, libGLESv2.so.2):
# links to the box's driver, set up by the postinst where the image lacks
# them (files/gl-links.sh)
RETROARCH_IPK_GROUP = BOXTYPE
RETROARCH_IPK_DEPENDENCIES = \
	libretro-core-info \
	retroarch-joypad-autoconfig \
	$(RETROLIB_CORES)
retroarch-ipk: $(addsuffix -ipk,libretro-core-info retroarch-joypad-autoconfig $(RETROLIB_CORES))
RETROARCH_IPK_SECTION = neutrino-plugin
RETROARCH_IPK_DESCRIPTION = RetroArch (libretro games)

retroarch: | $(TARGET_DIR)
	$(call generic-package)
