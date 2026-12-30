################################################################################
#
# evo-grab
#
################################################################################

# PNG screenshots of the box on its own (no neutrino, no evod): the decoder's
# picture from video0, the framebuffer and the pages of evo-browser and
# openhbbtvbrowser (over their screenshot FIFOs) in one image. Sources in
# source/evo/grab, built out of tree.
EVO_GRAB_VERSION = master
EVO_GRAB_DIR = evo-grab
EVO_GRAB_SOURCE = evo
EVO_GRAB_SITE = $(TC_GITHUB)
EVO_GRAB_SITE_METHOD = ni-git

EVO_GRAB_DEPENDENCIES = zlib

EVO_GRAB_SRC_DIR = $(SOURCE_DIR)/evo/grab
EVO_GRAB_OBJ_DIR = $(BUILD_DIR)/evo-grab-obj

EVO_GRAB_MAKE_OPTS = \
	CC="$(TARGET_CC)" \
	CFLAGS="$(TARGET_CFLAGS)" \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	B=$(EVO_GRAB_OBJ_DIR)

define EVO_GRAB_BUILD_CMDS
	$(INSTALL) -d $(EVO_GRAB_OBJ_DIR)
	$(TARGET_MAKE_ENV) $(MAKE) -C $(EVO_GRAB_SRC_DIR) $(EVO_GRAB_MAKE_OPTS) all
endef

define EVO_GRAB_INSTALL_CMDS
	$(INSTALL_EXEC) -D $(EVO_GRAB_OBJ_DIR)/evo-grab $(TARGET_bindir)/evo-grab
endef

# 'make evo-grab-ipk': for all armboxes, as evo-ipk (package/evo); it tells
# the HiSilicon boxes at run time
EVO_GRAB_IPK_GROUP = BOXTYPE
EVO_GRAB_IPK_VERSION = $(EVO_IPK_VERSION)
EVO_GRAB_IPK_DESCRIPTION = evo's screenshots

evo-grab: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))
