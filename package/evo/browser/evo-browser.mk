################################################################################
#
# evo-browser
#
################################################################################

# The window evo's interface runs in: WPE WebKit full screen and transparent,
# GPU rendering through wpebackend-stb (NXPL window on Broadcom, Mali fbdev on
# the HiSilicon boxes), the input devices grabbed and their key events handed
# on to the page raw. Sources in source/evo/browser.
EVO_BROWSER_VERSION = master
EVO_BROWSER_DIR = evo-browser
EVO_BROWSER_SOURCE = evo
EVO_BROWSER_SITE = $(TC_GITHUB)
EVO_BROWSER_SITE_METHOD = ni-git

EVO_BROWSER_DEPENDENCIES = wpewebkit wpebackend-stb wpe-browser

EVO_BROWSER_SRC_DIR = $(SOURCE_DIR)/evo/browser
EVO_BROWSER_OBJ_DIR = $(BUILD_DIR)/evo-browser-obj

EVO_BROWSER_MAKE_OPTS = \
	CC="$(TARGET_CC)" \
	CFLAGS="$(TARGET_CFLAGS)" \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	PKG_CONFIG="$(PKG_CONFIG)" \
	B=$(EVO_BROWSER_OBJ_DIR)

define EVO_BROWSER_BUILD_CMDS
	$(INSTALL) -d $(EVO_BROWSER_OBJ_DIR)
	$(TARGET_MAKE_ENV) $(MAKE) -C $(EVO_BROWSER_SRC_DIR) $(EVO_BROWSER_MAKE_OPTS) all
endef

define EVO_BROWSER_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(EVO_BROWSER_OBJ_DIR)/evo-browser $(TARGET_bindir)/evo-browser
endef

evo-browser: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))

# 'make evo-browser-ipk': for all armboxes, as evo-ipk (package/evo); the
# scripts of its HbbTV view and GIO's TLS module come with the add-on of
# wpe-browser, WPE WebKit with the libraries it links
EVO_BROWSER_IPK_GROUP = BOXTYPE
EVO_BROWSER_IPK_DEPENDENCIES = wpe-browser
# an image that has wpe-browser needs no add-on of it (package/pkg-ipk.mk
# refuses to pack one)
evo-browser-ipk: $(if $(wildcard $(ROOTFS_DIR)$(bindir)/wpe-browser),,wpe-browser-ipk)
EVO_BROWSER_IPK_VERSION = $(EVO_IPK_VERSION)
EVO_BROWSER_IPK_DESCRIPTION = evo's browser (WPE WebKit)
