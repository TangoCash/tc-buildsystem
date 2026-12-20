#
# makefile to switch the build directories to another armbox model and to
# build the images of several boxes without 'make clean' in between
#
# All armbox models build with the same toolchain configuration and the
# same target flags (see environment-build.mk); the packages that are not
# box specific come out the same for each of them. What differs is the
# kernel, the drivers and blobs, a few configuration packages and what is
# configured with the box model (libstb-hal, neutrino, the plugins).
#
# box-switch takes the files of these packages out of TARGET_DIR (by their
# lists in TARGET_FILES_LIST_DIR), drops their stamps and build directories
# and bootstraps for the new box; the next 'make image' builds only them.
# A package whose files one of them wrote over (<pkg>.taken, noted by
# support/scripts/pkg-files.sh) loses its stamp too and installs again.
#
#   make box-switch BOXMODEL=hd60
#   make box-switch BOXMODEL=hd51 IMAGE_LAYOUT=single
#
# box-images builds the images of BOX_IMAGES one after the other, each entry
# a box model, optionally with its layout behind a colon (hd51:single); the
# build directories are left for the last one (or for the BOXMODEL of
# config.local), so put the box you work with last.
#
#   make box-images BOX_IMAGES="hd51:single hd60 osmio4kplus hd51"
#
# The common packages keep the kernel headers of the toolchain they were
# built with; built for an older kernel they run on a newer one, the other
# way round a program may want a feature the older kernel lacks.
# box-switch tells when that is the case.
#
# -----------------------------------------------------------------------------

BOX_IMAGES ?= hd51:single hd60 osmio4kplus hd51

# packages whose build or installed files depend on the box model
BOX_SWITCH_PACKAGES = \
	kernel \
	blobs \
	hd5x-drivers hd5x-libgles \
	hd6x-drivers hd6x-libs hd6x-mali-drivers hd6x-libgles \
	edision-drivers edision-libgles edision-firmware \
	wlan-qcacld-20 firmware-qca6174 \
	vuplus-drivers vuplus-libgles vuplus-platform-util \
	libgles \
	dmxcsa \
	rtl8192eu rtl8812au rtl8822bu \
	busybox \
	init-scripts \
	sysconfdir \
	sysvinit \
	mdev \
	opkg \
	libstb-hal \
	neutrino neutrino-bin \
	neutrino-plugins \
	links \
	lcd4linux \
	graphlcd-base \
	wpebackend-stb \
	qt5base

# out-of-tree build directories, configured for the box
BOX_SWITCH_BUILD_DIRS = \
	$(LIBSTB_HAL_OBJ_DIR) \
	$(NEUTRINO_OBJ_DIR) \
	$(NEUTRINO_PLUGINS_OBJ_DIR) \
	$(WPEBACKEND_STB_OBJ_DIR) \
	$(ROOTFS_BASE) \
	$(IMAGE_BUILD_DIR)

# files made by file rules (init-scripts, sysconfdir, target-finish): they
# are no package's own and are not made again while they exist
BOX_SWITCH_FILES = \
	$(INIT_SCRIPTS_DEPENDENCIES) \
	$(filter-out $(TARGET_sysconfdir)/profile.d,$(SYSCONFDIR_DEPENDENCIES)) \
	$(TARGET_localstatedir)/etc/hostname \
	$(TARGET_DIR)/.version \
	$(TARGET_sysconfdir)/image-version \
	$(TARGET_sysconfdir)/issue

# box model, layout and kernel version the build directories are set up for
BOX_SWITCH_STATE = $(BUILD_DIR)/.box-switch
# kernel version of the toolchain the common packages were built with
BOX_SWITCH_COMMON_KERNEL = $(BUILD_DIR)/.box-switch-common-kernel

box-switch:
ifneq ($(BOXTYPE),armbox)
	$(error box-switch knows the armbox models only, not $(BOXMODEL))
endif
	@old=$$(cat $(BOX_SWITCH_STATE) 2>/dev/null); \
	stamps=$$(cd $(BUILD_DIR) 2>/dev/null && ls -d .coolstream-* .armbox-* .mipsbox-* 2>/dev/null); \
	new="$(BOXMODEL) $(IMAGE_LAYOUT) $(KERNEL_VERSION)"; \
	if [ -z "$$stamps" ]; then \
		echo "box-switch: the build directories are not bootstrapped yet, 'make bootstrap' for $(BOXMODEL)"; \
		$(MAKE) bootstrap; \
		echo "$$new" > $(BOX_SWITCH_STATE); \
		echo "$(KERNEL_VERSION)" > $(BOX_SWITCH_COMMON_KERNEL); \
		exit 0; \
	fi; \
	case "$$stamps" in \
		*coolstream-*|*mipsbox-*) \
			echo "box-switch: bootstrapped for '$$stamps', run 'make clean'"; exit 1;; \
	esac; \
	set -- $$stamps; \
	if [ $$# -gt 1 ]; then \
		echo "box-switch: bootstrapped for more than one box ($$stamps), run 'make clean'"; exit 1; \
	fi; \
	cur=$${1#.armbox-}; \
	[ -f $(BOX_SWITCH_COMMON_KERNEL) ] || \
		$(MAKE) --no-print-directory -s BOXMODEL=$$cur box-switch-kernel-version > $(BOX_SWITCH_COMMON_KERNEL); \
	if [ -z "$$old" ] || [ "$${old%% *}" != "$$cur" ]; then \
		old="$$cur ? ?"; \
	fi; \
	if [ "$$old" = "$$new" ]; then \
		echo "box-switch: already set up for $(BOXMODEL) ($(IMAGE_LAYOUT))"; \
		rm -rf $(ROOTFS_BASE) $(IMAGE_BUILD_DIR); \
		exit 0; \
	fi; \
	if [ "$$cur" = "$(BOXMODEL)" ]; then \
		echo "box-switch: $(BOXMODEL), layout $(IMAGE_LAYOUT): the kernel is built again"; \
		rm -f $(addprefix $(DEPS_DIR)/,kernel kernel.* kernel-$(BOXTYPE) kernel-modules-$(BOXTYPE)); \
		rm -rf $(BUILD_DIR)/linux-* $(ROOTFS_BASE) $(IMAGE_BUILD_DIR); \
	else \
		echo "box-switch: $$cur -> $(BOXMODEL) ($(IMAGE_LAYOUT))"; \
		for p in $(BOX_SWITCH_PACKAGES); do \
			list=$(TARGET_FILES_LIST_DIR)/$$p.list; \
			if [ -f $$list ]; then \
				while IFS= read -r f; do \
					rm -f "$(TARGET_DIR)$$f"; \
				done < $$list; \
			fi; \
			taken=$(TARGET_FILES_LIST_DIR)/$$p.taken; \
			if [ -f $$taken ]; then \
				for v in $$(cat $$taken); do \
					case " $(BOX_SWITCH_PACKAGES) " in \
						*" $$v "*) ;; \
						*) echo "box-switch: $$v installs again what $$p wrote over"; \
						   rm -f $(DEPS_DIR)/$$v;; \
					esac; \
				done; \
			fi; \
			rm -f $$list $$taken $(TARGET_FILES_LIST_DIR)/$$p.before; \
			rm -f $(DEPS_DIR)/$$p $(DEPS_DIR)/$$p.*; \
		done; \
		rm -f $(addprefix $(DEPS_DIR)/,kernel-$(BOXTYPE) kernel-modules-$(BOXTYPE)); \
		rm -rf $(TARGET_base_libdir)/modules; \
		for f in $(BOX_SWITCH_FILES); do \
			[ -d "$$f" ] || rm -f "$$f"; \
			n=$${f##*/}; \
			for l in $(TARGET_sysconfdir)/rc?.d/[SK][0-9][0-9]$$n; do \
				[ -L "$$l" ] && rm -f "$$l"; \
			done; \
		done; \
		rm -rf $(BUILD_DIR)/linux-* $(BOX_SWITCH_BUILD_DIRS); \
		rm -f $(BUILD_DIR)/$$1; \
		$(MAKE) bootstrap || exit 1; \
	fi; \
	echo "$$new" > $(BOX_SWITCH_STATE); \
	common=$$(cat $(BOX_SWITCH_COMMON_KERNEL)); \
	if [ -n "$$common" ] && [ "$$(printf '%s\n%s\n' "$$common" "$(KERNEL_VERSION)" | sort -V | head -1)" != "$$common" ]; then \
		echo "box-switch: NOTE: the common packages were built with the kernel headers of $$common,"; \
		echo "box-switch: newer than the kernel $(KERNEL_VERSION) of $(BOXMODEL)"; \
	fi

box-switch-kernel-version:
	@echo $(KERNEL_VERSION)

box-images:
	@failed=; done_=; \
	for b in $(BOX_IMAGES); do \
		box=$${b%%:*}; layout=; \
		case "$$b" in *:*) layout="IMAGE_LAYOUT=$${b#*:}";; esac; \
		echo "box-images: $$b"; \
		if $(MAKE) BOXMODEL=$$box $$layout box-switch && \
		   $(MAKE) BOXMODEL=$$box $$layout image; then \
			done_="$$done_ $$b"; \
		else \
			failed="$$failed $$b"; \
		fi; \
	done; \
	last=$$(cut -d' ' -f1 $(BOX_SWITCH_STATE)); \
	if [ "$$last" != "$(BOXMODEL)" ]; then \
		$(MAKE) BOXMODEL=$(BOXMODEL) box-switch; \
	fi; \
	echo "box-images: built:$${done_:- none}"; \
	if [ -n "$$failed" ]; then echo "box-images: FAILED:$$failed"; exit 1; fi

# -----------------------------------------------------------------------------

PHONY += box-switch
PHONY += box-switch-kernel-version
PHONY += box-images
