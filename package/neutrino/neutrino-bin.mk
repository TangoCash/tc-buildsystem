################################################################################
#
# neutrino-bin
#
################################################################################

NEUTRINO_BIN_DEPENDENCIES = libstb-hal-clean neutrino-clean

# What neutrino needs first, without the variables below: they are in the
# fingerprint of all packages built with them (package/pkg-cache.mk). neutrino
# itself is always built, the binary comes from its build directory; it gets
# no stamp, as only the binary is installed: 'make image' installs and packs
# the rest.
define NEUTRINO_BIN_BUILD
	$(MAKE) $(filter-out libstb-hal,$(NEUTRINO_DEPENDENCIES)) $(LIBSTB_HAL_DEPENDENCIES)
	$(MAKE) neutrino \
		LIBSTB_HAL_PKG_FLAGS="$(PKG_NO_DOWNLOAD)" \
		NEUTRINO_CACHE=NO \
		NEUTRINO_PKG_FLAGS="$(PKG_NO_DOWNLOAD) $(PKG_NO_INSTALL) $(PKG_NO_TOUCH)"
endef
NEUTRINO_BIN_INDIVIDUAL_HOOKS += NEUTRINO_BIN_BUILD

define NEUTRINO_BIN_INSTALL
	$(INSTALL_EXEC) -D $(NEUTRINO_OBJ_DIR)/src/neutrino $(TARGET_bindir)/neutrino
endef
NEUTRINO_BIN_INDIVIDUAL_HOOKS += NEUTRINO_BIN_INSTALL

# $(TARGET_DIR) stays unstripped: later packages link against its libraries
# and static archives, and gdb wants the symbols. Every build of neutrino-bin
# leaves a clean, stripped copy of it in $(ROOTFS_DIR) ($(BUILD_DIR)/rootfs,
# or its linuxrootfs1 with IMAGE_LAYOUT=subdirboot). Unlike 'make rootfs' it
# is a copy, not installed of the .ipk: it has neutrino as built now. Without
# the images of the kernel (KERNEL_BOOT_DIR), then rootfs-cleanup, rootfs-strip (no
# strip with DEBUG=yes),
# rootfs-opkg-status (the image as ni-image, which the .ipk add-ons are
# packed against: without it, they would take the image's libraries along)
define NEUTRINO_BIN_ROOTFS
	rm -rf $(ROOTFS_DIR)
	$(INSTALL) -d $(ROOTFS_DIR)
	tar -C $(TARGET_DIR) --exclude=./.kernel -cf - . | tar -C $(ROOTFS_DIR) -xf -
	$(MAKE) rootfs-cleanup rootfs-strip rootfs-opkg-status
	@$(call MESSAGE,"Stripped copy of $(TARGET_DIR): $(ROOTFS_DIR)")
endef
NEUTRINO_BIN_TARGET_FINALIZE_HOOKS += NEUTRINO_BIN_ROOTFS

neutrino-bin: | $(TARGET_DIR)
	$(call virtual-package,$(PKG_NO_TOUCH))
