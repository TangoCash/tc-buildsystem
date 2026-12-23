################################################################################
#
# widevine-cdm
#
################################################################################

# An init script only: Google does not allow its Widevine CDM in an image, so
# the box fetches it at boot, if it is missing, for libeplayer3
# (container/container_drm_cdm.cpp).
WIDEVINE_CDM_VERSION = local
WIDEVINE_CDM_DIR = widevine-cdm
WIDEVINE_CDM_SOURCE =
WIDEVINE_CDM_SITE =

define WIDEVINE_CDM_INSTALL_INIT_SYSV
	$(INSTALL_EXEC) -D $(PKG_FILES_DIR)/widevine-cdm.init $(TARGET_sysconfdir)/init.d/widevine-cdm
	$(UPDATE-RC.D) widevine-cdm start 98 2 3 4 5 .
endef

widevine-cdm: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_DOWNLOAD) $(PKG_NO_EXTRACT) $(PKG_NO_PATCHES) $(PKG_NO_BUILD) $(PKG_NO_INSTALL))
