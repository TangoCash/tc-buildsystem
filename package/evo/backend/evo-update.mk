################################################################################
#
# evo-update
#
################################################################################

# evo as an addon update (.bin, like wpe-browser-update): evod, its
# modules, the interface, evo-browser, evo-grab, evo.sh and the neutrino
# plugin, stripped, with the WPE WebKit stack the browser runs on. evo's
# update module finds it in the lists of /var/etc/update.urls by the "-evo"
# in its name and compares the date at the end of the version string with
# the date in /usr/share/evo/version, which the package carries with the
# same date; the version (YY.MM.build of package/evo/backend/evo.mk) stays the
# installed evo's and is named in the description.
# One update for all armboxes: nothing in it is tied to the GL driver (the
# browser's backend chooses its platform at run time, package/wpebackend-stb;
# evo-grab and evod look at the box at run time), the driver and its
# EGL/GLES names stay the image's.
EVO_UPDATE_FILES = \
	$(bindir)/evod \
	$(bindir)/evo-browser \
	$(bindir)/evo-grab \
	$(libdir)/evo \
	$(datadir)/evo \
	$(bindir)/evo.sh \
	$(datadir)/tuxbox/neutrino/plugins/evo.lua \
	$(datadir)/tuxbox/neutrino/plugins/evo.cfg \
	$(EVO_UPDATE_WPE_FILES)

# what WPE WebKit starts or dlopen()s, so no NEEDED entry names it: its
# processes and injected bundle, the backend, GIO's TLS module, the ICU data
# archive and fontconfig's configuration (the images have none); the scripts
# of the HbbTV view (libwpe-hbbtv of wpe-browser). Not the sonames libepoxy
# opens (libEGL.so.1, libGLESv2.so.2): links to the box's driver, set up by
# files/evo.postinst where the image lacks them
EVO_UPDATE_WPE_FILES = \
	$(libexecdir)/wpe-webkit-2.0 \
	$(libdir)/wpe-webkit-2.0 \
	$(libdir)/libWPEBackend-stb.so \
	$(libdir)/gio/modules/libgioopenssl.so \
	$(datadir)/icu \
	$(sysconfdir)/fonts/fonts.conf \
	$(datadir)/wpe-browser

# the boxes the update is for (box_model of /.version): the armboxes with
# their GL driver (package/libgles)
EVO_UPDATE_BOXES = \
	hd51 bre2ze4k h7 e4hdultra protek4k \
	hd60 hd61 multibox multiboxse \
	vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse \
	osmini4k osmio4k osmio4kplus

# the libraries the update's ELF files need that the image does not have:
# those neutrino needs, the toolchain's in /lib and the GL driver of the box
# are left out (as in wpe-browser-update)
EVO_UPDATE_IN_IMAGE = $(BUILD_DIR)/evo-update.image-libs
EVO_UPDATE_NEEDED = $(BUILD_DIR)/evo-update.needed
EVO_UPDATE_LIBS = $(BUILD_DIR)/evo-update.libs
EVO_UPDATE_GL_LIBS = '/lib(EGL|GLES|Mali|mali|gbm|nexus|nxpl|v3ddriver)'

# what the update checks in the image before it installs anything (see
# files/update-check.sh, which goes first into preinstall.sh)
EVO_UPDATE_REQUIRES = $(UPDATE_CTRL_DIR)/requires.txt

evo-update-libs:
	$(SUPPORT_DIR)/scripts/elf-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		$(TARGET_bindir)/neutrino > $(EVO_UPDATE_IN_IMAGE)
	find $(UPDATE_INST_DIR) -type f -print0 | $(SUPPORT_DIR)/scripts/elf-filter.sh \
		| xargs -0 -r $(SUPPORT_DIR)/scripts/elf-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		| sort -u > $(EVO_UPDATE_NEEDED)
	grep -vxF -f $(EVO_UPDATE_IN_IMAGE) $(EVO_UPDATE_NEEDED) \
		| grep -v '^$(base_libdir)/' \
		| grep -vE $(EVO_UPDATE_GL_LIBS) \
		> $(EVO_UPDATE_LIBS) || true
	$(CD) $(TARGET_DIR); \
		while read l; do \
			cp -a --parents .$$l $(UPDATE_INST_DIR); \
			cp -a --parents ./$$(realpath --relative-to=. .$$l) $(UPDATE_INST_DIR); \
		done < $(EVO_UPDATE_LIBS)
	@$(call MESSAGE,"Libraries: $$(tr '\n' ' ' < $(EVO_UPDATE_LIBS))")

# requires.txt: the boxes the update is for; the libraries evo needs that
# the update leaves out, with the file their name points to; the symbol
# versions the update's ELF files need from them (as wpe-browser-update)
evo-update-requires:
	for b in $(EVO_UPDATE_BOXES); do \
		echo "box $$b"; \
	done > $(EVO_UPDATE_REQUIRES)
	grep -vxF -f $(EVO_UPDATE_LIBS) $(EVO_UPDATE_NEEDED) \
		| while read l; do \
			echo "lib $$l $$(basename $$(realpath $(TARGET_DIR)$$l))"; \
		done >> $(EVO_UPDATE_REQUIRES)
	find $(UPDATE_INST_DIR) -type f -print0 | $(SUPPORT_DIR)/scripts/elf-filter.sh \
		| xargs -0 -r $(TARGET_READELF) -V 2>/dev/null \
		| awk '/^File: / { need = 0; file = ""; next } \
			/Version needs section/ { need = 1; next } \
			/Version (definition|symbols) section/ { need = 0; next } \
			need && /File: / { for (i = 1; i < NF; i++) if ($$i == "File:") file = $$(i + 1) } \
			need && /Name: / && file { for (i = 1; i < NF; i++) if ($$i == "Name:") print file, $$(i + 1) }' \
		| sort -u | while read so name; do \
			l=$$(grep -m1 "/$$so " $(EVO_UPDATE_REQUIRES) | cut -d' ' -f2); \
			test -n "$$l" && echo "ver $$l $$name"; \
		done >> $(EVO_UPDATE_REQUIRES); true
	@$(call MESSAGE,"Requires from the image: $$(grep -c . $(EVO_UPDATE_REQUIRES)) entries")
	$(RM) $(EVO_UPDATE_IN_IMAGE) $(EVO_UPDATE_NEEDED) $(EVO_UPDATE_LIBS)

# Images from before start-app: their start_neutrino is neutrino's, it is not
# replaced; the postinstall script adds the /var/etc/.evo check when it is
# missing (files/evo.postinst, the postinst of the add-on too)
evo-update:
	$(MAKE) neutrino evo evo-browser evo-grab
	$(MAKE) u-init
	cat $(PACKAGE_DIR)/evo/files/update-check.sh >> $(PREINSTALL_SH)
	cat $(PACKAGE_DIR)/evo/files/evo.postinst >> $(POSTINSTALL_SH)
	D=$$(date +%Y%m%d%H%M); \
	V=$$(awk 'NF > 1 { print $$1 }' $(TARGET_datadir)/evo/version); \
	for f in $(EVO_UPDATE_FILES); do \
		test -e $(TARGET_DIR)$$f || test -L $(TARGET_DIR)$$f || continue; \
		$(INSTALL) -d $(UPDATE_INST_DIR)$$(dirname $$f); \
		cp -a $(TARGET_DIR)$$f $(UPDATE_INST_DIR)$$f; \
	done; \
	echo "$$V $$D" > $(UPDATE_INST_DIR)$(datadir)/evo/version; \
	$(MAKE) evo-update-libs && \
	$(MAKE) strip STRIP_DIR=$(UPDATE_INST_DIR) && \
	$(MAKE) evo-update-requires && \
	find $(UPDATE_INST_DIR) -type d -empty -delete && \
	$(MAKE) u-update-bin \
			UPDATE_TYPE=A \
			UPDATE_DATE=$$D \
			UPDATE_MD5FILE=$(UPDATE_MD5FILE_BOXMODEL) \
			UPDATE_NAME=$(IMAGE_PREFIX)-$(BOXTYPE_SC)$(NEUTRINO_FLAVOUR_TAG)-evo \
			UPDATE_DESC="\"evo $$V [$(BOXTYPE_SC)] Addon\""

PHONY += evo-update evo-update-libs evo-update-requires
