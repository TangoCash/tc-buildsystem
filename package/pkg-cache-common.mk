################################################################################
#
# The cache the armboxes share
#
# The armboxes have the same toolchain (but for the kernel headers) and the
# same flags, so most packages are the same on all of them. Such a common
# package has one build archive for all armboxes, in
# .pkg-cache/<abi>/armbox/{build,index}: built for one box, it is unpacked
# for the others. Only what differs from box to box has its archive in
# .pkg-cache/<abi>/<box model>, as package/pkg-cache.mk describes it. The .ipk
# are packed per box all the same (but those with <PKG>_IPK_GROUP = BOXTYPE).
#
# A package is one of the box
#   - when it is in PKG_CACHE_BOX_PACKAGES
#   - when it is built with the kernel, or its .ipk is one of a group of
#     boxes (<PKG>_IPK_GROUP = YES)
#   - when a makefile of it names the box or the kernel
#     (PKG_CACHE_BOX_VARIABLES), unless it is in PKG_CACHE_COMMON_PACKAGES
# and common otherwise; <PKG>_CACHE_COMMON = YES or NO overrides all that.
# 'make print-pkg-cache-common' tells which is which.
#
# The fingerprint of a common package leaves the box out: the directories of
# the box are placeholders in the flags, and a package of the box it depends
# on (libgles) goes into it with its files and version only.
#
# Kernel headers: what is built with those of an older kernel runs on a newer
# one, not the other way round. The index has the kernel version a common
# package was built with next to the fingerprint; a box with an older kernel
# builds the package anew, and its archive then serves all.
#
# Text files with the paths of the box it was built for (.la, .pc,
# the config scripts in HOST_BOXMODEL_DIR) get those of the other box when they are unpacked
# (support/scripts/pkg-cache.sh). The RPATH of the binaries keeps the path; it
# is not there on the box, and on the build host -rpath-link comes first.
#
# BS_PKG_CACHE_COMMON=n: every box has all archives of its own.
#
################################################################################

BS_PKG_CACHE_COMMON ?= y

# the directory name of the shared cache; empty for boxes that share nothing
PKG_CACHE_COMMON = $(if $(filter $(BS_PKG_CACHE_COMMON),y),$(NI_OPKG_GROUP_BOXTYPE))

# packages that differ from box to box without naming it in their makefiles:
# the toolchain's own, what has files per box, what uses the DVB headers of
# the box's kernel, and what goes with a driver
PKG_CACHE_BOX_PACKAGES = \
	base-files libc \
	busybox mdev \
	dvbsnoop minisatip tvheadend \
	hd6x-libgles-headers \
	neutrino-bin \
	qt5% \
	$(PKG_CACHE_KERNEL_FEATURES)

# packages that turn on more with the headers of a newer kernel (getrandom,
# copy_file_range, NVMe, zoned block devices, V4L2 codecs); found by comparing
# the files of the hd51 (4.10) with those of the vuultimo4k (3.14)
PKG_CACHE_KERNEL_FEATURES = \
	chrony \
	e2fsprogs \
	expat \
	f2fs-tools \
	ffmpeg6 ffmpeg8 ffmpeg9 \
	libopenssl libopenssl-compat \
	mc \
	ofgwrite \
	python3 \
	rsync \
	sg3_utils \
	util-linux \
	wpa_supplicant \
	xfsprogs

# makefiles that name one of these are taken for box specific ...
PKG_CACHE_BOX_VARIABLES = \
	BOXMODEL BOXSERIES BOXFAMILY BOXNAME TARGET_BOX DRIVERS_BIN_DIR \
	KERNEL_VERSION KERNEL_DIR KERNEL_OBJ KERNEL_HEADERS LINUX_RUN_DEPMOD

# ... but for these: they only tell armboxes from the others, or name the box
# in the makefile of their update package
PKG_CACHE_COMMON_PACKAGES = \
	evo evo-browser evo-grab \
	ffmpeg2 \
	firmware \
	glib2 \
	libbluray \
	libcurl \
	libffi \
	libtirpc \
	mtd-utils \
	nfs-utils \
	pcre2 \
	pixman \
	retroarch \
	samba \
	wpe-browser

# -----------------------------------------------------------------------------

# the makefiles of a package
pkg-cache-makefiles = $(foreach f,$(call pkg-cache-pkg-files,$(1)),\
	$(if $(filter %.mk,$(f)),$(f),$(wildcard $(f)/*.mk $(f)/*/*.mk)))

# HOST_BOXMODEL_DIR has the config scripts, on every box alike
pkg-cache-names-box = $(strip $(foreach f,$(call pkg-cache-makefiles,$(1)),\
	$(eval PKG_CACHE_TEXT := $$(subst HOST_BOXMODEL_DIR,,$$(file <$(f))))\
	$(foreach v,$(PKG_CACHE_BOX_VARIABLES),$(findstring $(v),$(PKG_CACHE_TEXT)))))

# y for a common package; host packages are built once for all boxes anyway
pkg-cache-is-common-new = $(strip $(if $(PKG_CACHE_COMMON),\
	$(if $(filter host-%,$(1)),y,\
	$(if $($(call UPPERCASE,$(1))_CACHE_COMMON),$(filter $($(call UPPERCASE,$(1))_CACHE_COMMON:YES=y),y),\
	$(if $(filter $(PKG_CACHE_BOX_PACKAGES),$(1)),,\
	$(if $(filter $($(call UPPERCASE,$(1))_DEPENDENCIES),kernel kernel-headers kernel-tarball),,\
	$(if $(filter $($(call UPPERCASE,$(1))_IPK_GROUP),YES),,\
	$(if $(filter $(1),$(PKG_CACHE_COMMON_PACKAGES)),y,\
	$(if $(call pkg-cache-names-box,$(1)),,y)))))))))
pkg-cache-is-common = $(if $(filter $(origin PKG_CACHE_IS_COMMON_$(1)),undefined),$(eval PKG_CACHE_IS_COMMON_$(1) := $$(call pkg-cache-is-common-new,$(1))))$(PKG_CACHE_IS_COMMON_$(1))

# -----------------------------------------------------------------------------

# the paths of the box as placeholders; BUILD_DIR and CROSS_DIR have the
# kernel version in them; HOST_BOXMODEL_DIR counts as HOST_DIR
# TARGET_DIR first, it is in BUILD_DIR
pkg-cache-no-paths = $(subst $(HOST_BOXMODEL_DIR),$(HOST_DIR),$(call pkg-cache-no-target-paths,$(1)))
pkg-cache-no-target-paths = $(subst $(CROSS_DIR),@CROSS_DIR@,$(subst $(BUILD_DIR),@BUILD_DIR@,$(subst $(TARGET_DIR),@TARGET_DIR@,$(1))))

PKG_CACHE_BUILD_VARIABLES_BOX = BOXSERIES BOXFAMILY modulesdir

# config.local without comments, the box and the kind of image
pkg-cache-hash-config = $(shell sed -E \
	-e '/^[[:space:]]*(\#|$$)/d' \
	-e '/^[[:space:]]*(export[[:space:]]+)?(BOXMODEL|BOXSERIES|BOXFAMILY|BOX_IMAGES|IMAGE_[A-Z_]*|BS_JLEVEL)[[:space:]]*[:?+]?=/d' \
	$(BASE_DIR)/config.local 2>/dev/null | sha256sum | cut -c1-64)

define pkg-cache-common-inputs
abi $(IPK_ABI)
box $(PKG_CACHE_COMMON)
infra $(call pkg-cache-hash-files,$(PKG_CACHE_INFRA))
$(subst $(sep)$(space),$(sep),$(foreach v,$(filter-out $(PKG_CACHE_BUILD_VARIABLES_BOX),$(PKG_CACHE_BUILD_VARIABLES)),$(v)=$(call pkg-cache-no-paths,$(strip $(filter-out PATH=%,$($(v)))))$(sep)))
config $(pkg-cache-hash-config)
$(subst $(sep)$(space),$(sep),$(foreach v,$(filter-out BOXSERIES BOXFAMILY,$(strip $(pkg-cache-variables))),$(v)=$(call pkg-cache-no-paths,$(value $(v)))$(sep)))
endef

# what all common packages have in common, once per make
pkg-cache-common-global = $(if $(PKG_CACHE_COMMON_FP),,$(eval PKG_CACHE_COMMON_FP := $$(call pkg-cache-write-hash,.common,$$(pkg-cache-common-inputs))))$(PKG_CACHE_COMMON_FP)

# a package of the box as dependency of a common one: without the box, and
# without what only that box has below it
define pkg-cache-neutral
$(call pkg-cache-var,$(1),VERSION) $(if $(call pkg-cache-git,$(1)),$(call pkg-cache-git-state,$(1))) $(call pkg-cache-hash-files,$(call pkg-cache-pkg-files,$(1)))
endef

# the fingerprint of the dependency (2) in that of the package (1)
pkg-cache-dep-fp = $(if $(and $(call pkg-cache-is-common,$(1)),$(if $(call pkg-cache-is-common,$(2)),,y)),of the box $(strip $(call pkg-cache-neutral,$(2))),$(call pkg-cache-fp,$(2)))

# -----------------------------------------------------------------------------

# the directory of the cache a package is in
pkg-cache-dir = $(CACHE_DIR)/$(IPK_ABI)/$(if $(call pkg-cache-is-common,$(1)),$(PKG_CACHE_COMMON),$(BOXMODEL))

# what is in the index: the fingerprint, and the kernel of a common package
pkg-cache-index-line = $(call pkg-cache-fp,$(1))$(if $(call pkg-cache-is-common,$(1)), $(KERNEL_VERSION))

# shell: true when the index has the fingerprint, with a kernel not newer
# than that of the box
pkg-cache-index-test = { read -r fp kernel < $(call pkg-cache-index,$(1)); } 2>/dev/null && \
	test "$$fp" = "$(call pkg-cache-fp,$(1))" \
	$(if $(call pkg-cache-is-common,$(1)),&& test -n "$$kernel" && printf '%s\n' "$$kernel" "$(KERNEL_VERSION)" | sort -V -C)

# the paths of the box, for pkg-cache.sh
PKG_CACHE_ENV = PKG_CACHE_PATHS="$(TARGET_DIR) $(BUILD_DIR) $(CROSS_DIR) $(HOST_BOXMODEL_DIR)"

# The .ipk of a common package: another box may have built it anew since this
# one packed it. A note says of which archive the .ipk in the feed is.
pkg-cache-packed = $(CACHE_DIR)/$(IPK_ABI)/$(if $(filter $($(call UPPERCASE,$(1))_IPK_GROUP),BOXTYPE),$(PKG_CACHE_COMMON),$(BOXMODEL))/packed/$(1)

# y when this box has the .ipk of what the cache has
pkg-cache-ipk-current = $(and \
	$(wildcard $(foreach d,$(BOXMODEL) $(NI_OPKG_GROUP) $(NI_OPKG_GROUP_BOXTYPE),$(CACHE_DIR)/$(IPK_ABI)/$(d)/content-image/$(1))),\
	$(if $(call pkg-cache-is-common,$(1)),$(shell cmp -s $(call pkg-cache-index,$(1)) $(call pkg-cache-packed,$(1)) && echo y),y))

# after packing, with the index written
define PKG_CACHE_NOTE_PACKED
	$(if $(call pkg-cache-is-common,$(pkgname)),
	$(Q)if test -f $(call pkg-cache-index,$(pkgname)); then \
		mkdir -p $(dir $(call pkg-cache-packed,$(pkgname))) && \
		cp $(call pkg-cache-index,$(pkgname)) $(call pkg-cache-packed,$(pkgname)); \
	fi)
endef

# -----------------------------------------------------------------------------

print-pkg-cache-common:
	@$(foreach p,$(PKG_CACHE_TARGETS),printf '%-8s %s\n' $(if $(call pkg-cache-is-common,$(p)),common,box) $(p);)

PHONY += print-pkg-cache-common
