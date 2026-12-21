################################################################################
#
# retroarch update: RetroArch with its cores as update package (.bin)
#
################################################################################

# like wpe-browser-update: RetroArch, its launcher and neutrino plugin, the
# cores of $(RETROLIB_CORES) with their data, stripped, and the libraries
# the image does not have; the image's are checked before the install
# (requires.txt). One update for all armboxes: RetroArch chooses the GL
# platform at run time (patches/0001-gfx-stb-context.patch), the driver and
# its EGL/GLES names stay the image's.
RETROARCH_UPDATE_FILES = \
	$(bindir)/retroarch \
	$(bindir)/retroarch.sh \
	$(datadir)/tuxbox/neutrino/plugins/retroarch.cfg \
	$(datadir)/tuxbox/neutrino/plugins/retroarch.so \
	$(RETROLIB_CORES_DIR) \
	$(RETROLIB_DATA_DIR)

# libraries every image has: those neutrino needs, the toolchain's in /lib,
# and the GL driver of the box (blobs). Not the sonames RetroArch opens
# (libEGL.so.1, libGLESv2.so.2): links to the box's driver, set up by
# files/gl-links.sh where the image lacks them
RETROARCH_UPDATE_IN_IMAGE = $(BUILD_DIR)/retroarch-update.image-libs
RETROARCH_UPDATE_NEEDED = $(BUILD_DIR)/retroarch-update.needed
RETROARCH_UPDATE_LIBS = $(BUILD_DIR)/retroarch-update.libs
RETROARCH_UPDATE_GL_LIBS = '/lib(EGL|GLES|Mali|mali|gbm|nexus|nxpl|v3ddriver)'

# what the update checks in the image before it installs anything (see
# files/update-check.sh, which goes first into preinstall.sh)
RETROARCH_UPDATE_REQUIRES = $(UPDATE_CTRL_DIR)/requires.txt

# the functions of neutrino the launcher uses
RETROARCH_UPDATE_NEUTRINO = \
	statusplayback

define RETROARCH_UPDATE_SCRIPTS
	cat $(PACKAGE_DIR)/retrolib/retroarch/files/update-check.sh	>> $(PREINSTALL_SH)
	echo "killall retroarch 2>/dev/null; sleep 1"	>> $(PREINSTALL_SH)
	cat $(PACKAGE_DIR)/retrolib/retroarch/files/gl-links.sh	>> $(POSTINSTALL_SH)
	echo "wget -q -O /dev/null http://localhost/control/reloadplugins"	>> $(POSTINSTALL_SH)
	echo "wget -q -O /dev/null 'http://localhost/control/message?popup=RetroArch%20installiert.'"	>> $(POSTINSTALL_SH)
endef

define RETROARCH_UPDATE_COLLECT
	$(CD) $(TARGET_DIR); \
		for f in $(RETROARCH_UPDATE_FILES); do \
			cp -a --parents .$$f $(UPDATE_INST_DIR); \
		done
	$(SUPPORT_DIR)/scripts/elf-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		$(TARGET_bindir)/neutrino > $(RETROARCH_UPDATE_IN_IMAGE)
	find $(UPDATE_INST_DIR) -type f -print0 | $(SUPPORT_DIR)/scripts/elf-filter.sh \
		| xargs -0 -r $(SUPPORT_DIR)/scripts/elf-libs.sh $(TARGET_READELF) $(TARGET_DIR) \
		| sort -u > $(RETROARCH_UPDATE_NEEDED)
	grep -vxF -f $(RETROARCH_UPDATE_IN_IMAGE) $(RETROARCH_UPDATE_NEEDED) \
		| grep -v '^$(base_libdir)/' \
		| grep -vE $(RETROARCH_UPDATE_GL_LIBS) \
		> $(RETROARCH_UPDATE_LIBS) || true
	$(CD) $(TARGET_DIR); \
		while read l; do \
			cp -a --parents .$$l $(UPDATE_INST_DIR); \
			cp -a --parents ./$$(realpath --relative-to=. .$$l) $(UPDATE_INST_DIR); \
		done < $(RETROARCH_UPDATE_LIBS)
	@$(call MESSAGE,"Libraries: $$(tr '\n' ' ' < $(RETROARCH_UPDATE_LIBS))")
endef

# requires.txt: the boxes the update is for; the libraries RetroArch needs
# that the update leaves out, with the file their name
# points to; the symbol versions the update's ELF files need from them; the
# functions of neutrino
define RETROARCH_UPDATE_REQUIREMENTS
	for b in $(RETROARCH_UPDATE_BOXES); do \
		echo "box $$b"; \
	done > $(RETROARCH_UPDATE_REQUIRES)
	grep -vxF -f $(RETROARCH_UPDATE_LIBS) $(RETROARCH_UPDATE_NEEDED) \
		| while read l; do \
			echo "lib $$l $$(basename $$(realpath $(TARGET_DIR)$$l))"; \
		done >> $(RETROARCH_UPDATE_REQUIRES)
	find $(UPDATE_INST_DIR) -type f -print0 | $(SUPPORT_DIR)/scripts/elf-filter.sh \
		| xargs -0 -r $(TARGET_READELF) -V 2>/dev/null \
		| awk '/^File: / { need = 0; file = ""; next } \
			/Version needs section/ { need = 1; next } \
			/Version (definition|symbols) section/ { need = 0; next } \
			need && /File: / { for (i = 1; i < NF; i++) if ($$i == "File:") file = $$(i + 1) } \
			need && /Name: / && file { for (i = 1; i < NF; i++) if ($$i == "Name:") print file, $$(i + 1) }' \
		| sort -u | while read so name; do \
			l=$$(grep -m1 "/$$so " $(RETROARCH_UPDATE_REQUIRES) | cut -d' ' -f2); \
			test -n "$$l" && echo "ver $$l $$name"; \
		done >> $(RETROARCH_UPDATE_REQUIRES); true
	for t in $(RETROARCH_UPDATE_NEUTRINO); do \
		grep -qF "$$t" $(TARGET_bindir)/neutrino || \
			{ echo "$(TARGET_bindir)/neutrino lacks $$t" >&2; exit 1; }; \
		echo "str $(bindir)/neutrino $$t"; \
	done >> $(RETROARCH_UPDATE_REQUIRES)
	@$(call MESSAGE,"Requires from the image: $$(grep -c . $(RETROARCH_UPDATE_REQUIRES)) entries")
	rm -f $(RETROARCH_UPDATE_IN_IMAGE) $(RETROARCH_UPDATE_NEEDED) $(RETROARCH_UPDATE_LIBS)
endef

# the boxes the update is for (box_model of /.version): the armboxes with
# their GL driver (package/libgles)
RETROARCH_UPDATE_BOXES = \
	hd51 bre2ze4k h7 e4hdultra protek4k \
	hd60 hd61 multibox multiboxse \
	vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse \
	osmini4k osmio4k osmio4kplus

retroarch-update:
	$(MAKE) neutrino retrolib
	$(MAKE) u-init
	$(RETROARCH_UPDATE_SCRIPTS)
	$(RETROARCH_UPDATE_COLLECT)
	$(MAKE) strip STRIP_DIR=$(UPDATE_INST_DIR)
	$(RETROARCH_UPDATE_REQUIREMENTS)
	find $(UPDATE_INST_DIR) -type d -empty -delete
	@$(call MESSAGE,"Update content: $$(du -sh $(UPDATE_INST_DIR) | cut -f1)")
	$(MAKE) u-update-bin \
			UPDATE_TYPE=A \
			UPDATE_DATE=$(shell date +%Y%m%d%H%M) \
			UPDATE_MD5FILE=$(UPDATE_MD5FILE_BOXMODEL) \
			UPDATE_NAME=$(IMAGE_PREFIX)-$(BOXTYPE_SC)$(NEUTRINO_FLAVOUR_TAG)-retroarch \
			UPDATE_DESC='"RetroArch [$(BOXTYPE_SC)] Addon"'

PHONY += retroarch-update
