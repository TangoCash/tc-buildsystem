################################################################################
#
# wpe-browser update: WPE-Browser with its WPE WebKit stack as update package (.bin)
#
################################################################################

# like openhbbtvbrowser-update: the browser, its scripts and neutrino plugin,
# stripped, with the WPE WebKit stack it runs on and the libraries the image
# does not have; the image's are checked before the install (requires.txt)
WPE_BROWSER_UPDATE_FILES = \
	$(bindir)/wpe-browser \
	$(datadir)/wpe-browser \
	$(datadir)/tuxbox/neutrino/plugins/hbbtv.lua \
	$(datadir)/tuxbox/neutrino/plugins/hbbtv.cfg \
	$(WPE_BROWSER_UPDATE_WPE_FILES)

# what WPE WebKit starts or dlopen()s, so no NEEDED entry names it: its
# processes and injected bundle, the backend, GIO's TLS module, the ICU data
# archive, fontconfig's configuration (the images have none) and the sonames
# libepoxy opens (libgles: links to the box's GL driver, which the image has)
WPE_BROWSER_UPDATE_WPE_FILES = \
	$(libexecdir)/wpe-webkit-2.0 \
	$(libdir)/wpe-webkit-2.0 \
	$(libdir)/libWPEBackend-stb.so \
	$(libdir)/gio/modules/libgioopenssl.so \
	$(datadir)/icu \
	$(sysconfdir)/fonts/fonts.conf \
	$(libdir)/libEGL.so.1 \
	$(libdir)/libGLESv2.so.2

# libraries every image has: those neutrino needs, the toolchain's in /lib,
# and the GL driver of the box (blobs)
WPE_BROWSER_UPDATE_IN_IMAGE = $(BUILD_DIR)/wpe-browser-update.image-libs
WPE_BROWSER_UPDATE_NEEDED = $(BUILD_DIR)/wpe-browser-update.needed
WPE_BROWSER_UPDATE_LIBS = $(BUILD_DIR)/wpe-browser-update.libs
WPE_BROWSER_UPDATE_GL_LIBS = '/lib(EGL|GLES|Mali|mali|gbm|nexus|nxpl|v3ddriver)'

# what the update checks in the image before it installs anything (see
# files/update-check.sh, which goes first into preinstall.sh)
WPE_BROWSER_UPDATE_REQUIRES = $(UPDATE_CTRL_DIR)/requires.txt

# the functions of neutrino hbbtv.lua and the video shim use
WPE_BROWSER_UPDATE_NEUTRINO = \
	/api/v1/hbbtv \
	HbbtvToken

define WPE_BROWSER_UPDATE_SCRIPTS
	cat $(PACKAGE_DIR)/wpe-browser/files/update-check.sh	>> $(PREINSTALL_SH)
	echo "killall wpe-browser openhbbtvbrowser 2>/dev/null; sleep 1"	>> $(PREINSTALL_SH)
	echo "wget -q -O /dev/null http://localhost/control/reloadplugins"	>> $(POSTINSTALL_SH)
	echo "wget -q -O /dev/null 'http://localhost/control/message?popup=WPE-Browser%20installiert.'"	>> $(POSTINSTALL_SH)
endef

define WPE_BROWSER_UPDATE_COLLECT
	$(CD) $(TARGET_DIR); \
		for f in $(WPE_BROWSER_UPDATE_FILES); do \
			cp -a --parents .$$f $(UPDATE_INST_DIR); \
		done
	$(SUPPORT_DIR)/scripts/elf-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		$(TARGET_bindir)/neutrino > $(WPE_BROWSER_UPDATE_IN_IMAGE)
	find $(UPDATE_INST_DIR) -type f -print0 | $(SUPPORT_DIR)/scripts/elf-filter.sh \
		| xargs -0 -r $(SUPPORT_DIR)/scripts/elf-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		| sort -u > $(WPE_BROWSER_UPDATE_NEEDED)
	grep -vxF -f $(WPE_BROWSER_UPDATE_IN_IMAGE) $(WPE_BROWSER_UPDATE_NEEDED) \
		| grep -v '^$(base_libdir)/' \
		| grep -vE $(WPE_BROWSER_UPDATE_GL_LIBS) \
		> $(WPE_BROWSER_UPDATE_LIBS) || true
	$(CD) $(TARGET_DIR); \
		while read l; do \
			cp -a --parents .$$l $(UPDATE_INST_DIR); \
			cp -a --parents ./$$(realpath --relative-to=. .$$l) $(UPDATE_INST_DIR); \
		done < $(WPE_BROWSER_UPDATE_LIBS)
	@$(call MESSAGE,"Libraries: $$(tr '\n' ' ' < $(WPE_BROWSER_UPDATE_LIBS))")
endef

# requires.txt: the boxes the update is for; the libraries the browser
# needs that the update leaves out, with the file their name points to; the
# symbol versions the update's ELF files need from them; the functions of
# neutrino
define WPE_BROWSER_UPDATE_REQUIREMENTS
	for b in $(WPE_BROWSER_UPDATE_BOXES); do \
		echo "box $$b"; \
	done > $(WPE_BROWSER_UPDATE_REQUIRES)
	grep -vxF -f $(WPE_BROWSER_UPDATE_LIBS) $(WPE_BROWSER_UPDATE_NEEDED) \
		| while read l; do \
			echo "lib $$l $$(basename $$(realpath $(TARGET_DIR)$$l))"; \
		done >> $(WPE_BROWSER_UPDATE_REQUIRES)
	find $(UPDATE_INST_DIR) -type f -print0 | $(SUPPORT_DIR)/scripts/elf-filter.sh \
		| xargs -0 -r $(TARGET_READELF) -V 2>/dev/null \
		| awk '/^File: / { need = 0; file = ""; next } \
			/Version needs section/ { need = 1; next } \
			/Version (definition|symbols) section/ { need = 0; next } \
			need && /File: / { for (i = 1; i < NF; i++) if ($$i == "File:") file = $$(i + 1) } \
			need && /Name: / && file { for (i = 1; i < NF; i++) if ($$i == "Name:") print file, $$(i + 1) }' \
		| sort -u | while read so name; do \
			l=$$(grep -m1 "/$$so " $(WPE_BROWSER_UPDATE_REQUIRES) | cut -d' ' -f2); \
			test -n "$$l" && echo "ver $$l $$name"; \
		done >> $(WPE_BROWSER_UPDATE_REQUIRES); true
	for t in $(WPE_BROWSER_UPDATE_NEUTRINO); do \
		grep -qF "$$t" $(TARGET_bindir)/neutrino || \
			{ echo "$(TARGET_bindir)/neutrino lacks $$t" >&2; exit 1; }; \
		echo "str $(bindir)/neutrino $$t"; \
	done >> $(WPE_BROWSER_UPDATE_REQUIRES)
	@$(call MESSAGE,"Requires from the image: $$(grep -c . $(WPE_BROWSER_UPDATE_REQUIRES)) entries")
	rm -f $(WPE_BROWSER_UPDATE_IN_IMAGE) $(WPE_BROWSER_UPDATE_NEEDED) $(WPE_BROWSER_UPDATE_LIBS)
endef

# one update for the boxes of a GLES driver (as package/libgles chooses it):
# the driver stays the image's, the rest is the same for all of them; the
# update installs only on these boxes (box_model of /.version)
WPE_BROWSER_UPDATE_HD5X = hd51 bre2ze4k h7 e4hdultra protek4k
WPE_BROWSER_UPDATE_HD6X = hd60 hd61 multibox multiboxse
WPE_BROWSER_UPDATE_VUPLUS = vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse
WPE_BROWSER_UPDATE_EDISION = osmini4k osmio4k osmio4kplus

ifeq ($(BOXMODEL),$(filter $(BOXMODEL),$(WPE_BROWSER_UPDATE_HD5X)))
  WPE_BROWSER_UPDATE_FAMILY = hd5x
  WPE_BROWSER_UPDATE_BOXES = $(WPE_BROWSER_UPDATE_HD5X)
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),$(WPE_BROWSER_UPDATE_HD6X)))
  WPE_BROWSER_UPDATE_FAMILY = hd6x
  WPE_BROWSER_UPDATE_BOXES = $(WPE_BROWSER_UPDATE_HD6X)
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),$(WPE_BROWSER_UPDATE_VUPLUS)))
  WPE_BROWSER_UPDATE_FAMILY = vuplus
  WPE_BROWSER_UPDATE_BOXES = $(WPE_BROWSER_UPDATE_VUPLUS)
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),$(WPE_BROWSER_UPDATE_EDISION)))
  WPE_BROWSER_UPDATE_FAMILY = edision
  WPE_BROWSER_UPDATE_BOXES = $(WPE_BROWSER_UPDATE_EDISION)
else
  WPE_BROWSER_UPDATE_FAMILY = $(BOXMODEL)
  WPE_BROWSER_UPDATE_BOXES = $(BOXMODEL)
endif

wpe-browser-update:
	$(MAKE) neutrino wpe-browser
	$(MAKE) u-init
	$(WPE_BROWSER_UPDATE_SCRIPTS)
	$(WPE_BROWSER_UPDATE_COLLECT)
	$(MAKE) strip STRIP_DIR=$(UPDATE_INST_DIR)
	$(WPE_BROWSER_UPDATE_REQUIREMENTS)
	find $(UPDATE_INST_DIR) -type d -empty -delete
	@$(call MESSAGE,"Update content: $$(du -sh $(UPDATE_INST_DIR) | cut -f1)")
	$(MAKE) u-update-bin \
			UPDATE_TYPE=A \
			UPDATE_DATE=$(shell date +%Y%m%d%H%M) \
			UPDATE_MD5FILE=$(UPDATE_MD5FILE_BOXMODEL) \
			UPDATE_NAME=$(IMAGE_PREFIX)-$(BOXTYPE_SC)-$(WPE_BROWSER_UPDATE_FAMILY)$(NEUTRINO_FLAVOUR_TAG)-wpe-browser \
			UPDATE_DESC='"WPE-Browser [$(BOXTYPE_SC)][$(WPE_BROWSER_UPDATE_FAMILY)] Addon"'

PHONY += wpe-browser-update
