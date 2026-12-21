################################################################################
#
# wpe-browser
#
################################################################################

# HbbTV browser on WPE WebKit (github.com/TangoCash/wpe-browser): the
# polyfill of openhbbtvbrowser, <video> on the receiver's player (neutrino's
# /api/v1/hbbtv), GPU rendering through wpebackend-stb. Also libwpe-hbbtv
# (static, <wpe-hbbtv/hbbtv.h>): the HbbTV view for other WPE browsers.
# Built from source/wpe-browser, which the download clones or updates
# (git pull) before each build, as libstb-hal and neutrino; local changes
# there are built as they are.
WPE_BROWSER_VERSION = main
WPE_BROWSER_DIR = wpe-browser
WPE_BROWSER_SOURCE = wpe-browser
WPE_BROWSER_SITE = $(TC_GITHUB)
WPE_BROWSER_SITE_METHOD = ni-git

WPE_BROWSER_DEPENDENCIES = wpewebkit wpebackend-stb

WPE_BROWSER_SRC_DIR = $(SOURCE_DIR)/wpe-browser
WPE_BROWSER_OBJ_DIR = $(BUILD_DIR)/wpe-browser-obj

# the backend is a package of its own (other WPE browsers use it too)
WPE_BROWSER_MAKE_OPTS = \
	CC="$(TARGET_CC)" \
	AR="$(TARGET_AR)" \
	CFLAGS="$(TARGET_CFLAGS)" \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	PKG_CONFIG="$(PKG_CONFIG)" \
	BACKEND=installed \
	PREFIX=$(prefix) \
	B=$(WPE_BROWSER_OBJ_DIR)

define WPE_BROWSER_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) all
endef

# with its neutrino plugin: hbbtv.lua and hbbtv.cfg, the same names as
# openhbbtvbrowser's; an image has one of the two browsers
define WPE_BROWSER_INSTALL_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) install DESTDIR=$(TARGET_DIR)
	$(TARGET_MAKE_ENV) $(MAKE) -C $(WPE_BROWSER_SRC_DIR) $(WPE_BROWSER_MAKE_OPTS) install-wpe-browser-plugin DESTDIR=$(TARGET_DIR) \
		NEUTRINO_PLUGINDIR=$(datadir)/tuxbox/neutrino/plugins
endef

wpe-browser: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))

# -----------------------------------------------------------------------------

# 'make wpe-browser-ipk': the browser as add-on for opkg (package/pkg-ipk.mk),
# for images without it (BS_PACKAGES_SKIP); WPE WebKit and what else the
# image lacks come as add-ons of their own, from the packages that installed
# them. Packed for the group of boxes with the GL driver of this one (v3d or
# mali, NI_OPKG_GROUP), as the backend is built against it; a box in no
# group gets it for itself.
WPE_BROWSER_IPK_GROUP = $(if $(NI_OPKG_GROUP),YES)

# libwpe opens the backend with dlopen() (wpe_loader_init), libepoxy the
# sonames of the GL driver (package/libgles)
WPE_BROWSER_IPK_DLOPEN = \
	libWPEBackend-stb.so \
	libEGL.so.1 libGLESv2.so.2

# https: GIO loads its TLS module (a plugin, no soname to follow)
WPE_BROWSER_IPK_DEPENDENCIES = glib-networking
wpe-browser-ipk: glib-networking-ipk

WPE_BROWSER_IPK_VERSION = 0.1
WPE_BROWSER_IPK_SECTION = neutrino-plugin
WPE_BROWSER_IPK_DESCRIPTION = WPE-Browser (HbbTV, WPE WebKit)
