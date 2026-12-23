################################################################################
#
# widevine-cdm
#
################################################################################

# An init script only: Google does not allow its Widevine CDM in an image, so
# the box fetches it at boot, if it is missing, for libeplayer3
# (container/container_drm_cdm.cpp).
define WIDEVINE_CDM_INSTALL_INIT_SYSV
	$(INSTALL_EXEC) -D $(PKG_FILES_DIR)/widevine-cdm.init $(TARGET_sysconfdir)/init.d/widevine-cdm
	$(UPDATE-RC.D) widevine-cdm start 98 S .
endef

widevine-cdm: | $(TARGET_DIR)
	$(call virtual-package)
