################################################################################
#
# evo
#
################################################################################

# evo: a receiver interface of its own, an alternative to neutrino. evod (the
# backend, C++17) owns the DVB devices on the Linux DVB API and serves the
# interface (React, bundled with esbuild) over HTTP; every feature is a module
# (/usr/lib/evo/modules/<name>.so). Sources: github.com/TangoCash/evo in
# source/evo (backend/, ui/), which the download clones or updates (git pull)
# before each build, as libstb-hal and neutrino; local changes there are
# built as they are.
# /usr/bin/evo.sh (dist/) runs evo in place of neutrino when
# /var/etc/.start-app says "evo" (/etc/init.d/start-app, package/sysvinit);
# the neutrino plugin evo.lua (power menu, "Zu evo wechseln") sets it and ends
# neutrino.
#
# Layout as Buildroot's local packages: built out of tree (EVO_OBJ_DIR), the
# source directory stays clean. The interface is bundled with the build
# host's node (as the browser's own JS); npm ci runs once, when its
# node_modules are missing.
EVO_VERSION = master
EVO_DIR = evo
EVO_SOURCE = evo
EVO_SITE = $(TC_GITHUB)
EVO_SITE_METHOD = ni-git

# libstb-hal: its source tree, for libeplayer3 (the player module builds
# the sources in itself, see EPLAYER3_DIR); ffmpeg, libcurl, openssl, zlib
# for libeplayer3; evo-browser (shows the interface) and evo-grab
# (screenshots) belong to evo, so `make evo` builds them too
EVO_DEPENDENCIES = alsa-lib jsoncpp libmicrohttpd pugixml libstb-hal ffmpeg libcurl openssl zlib freetype libpng \
	evo-browser evo-grab

EVO_SRC_DIR = $(SOURCE_DIR)/$(EVO_DIR)
EVO_OBJ_DIR = $(BUILD_DIR)/$(EVO_DIR)-obj

# all modules unless the menuconfig narrows it down
EVO_MODULES ?=

EVO_MAKE_OPTS = \
	CC="$(TARGET_CC)" \
	CXX="$(TARGET_CXX)" \
	CFLAGS="$(TARGET_CFLAGS)" \
	CXXFLAGS="$(TARGET_CXXFLAGS)" \
	EPLAYER3_DIR=$(SOURCE_DIR)/$(LIBSTB_HAL_DIR)/libeplayer3 \
	LDFLAGS="$(TARGET_LDFLAGS)" \
	PKG_CONFIG="$(PKG_CONFIG)" \
	B=$(EVO_OBJ_DIR) \
	$(if $(EVO_MODULES),MODULES="$(EVO_MODULES)")

define EVO_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(EVO_SRC_DIR)/backend $(EVO_MAKE_OPTS) all
	$(CD) $(EVO_SRC_DIR)/ui; \
		test -d node_modules || npm ci --no-audit --no-fund; \
		npm run build
endef

# evo's version: YY.MM.build, the build counted per month (every install of
# the package one more, from 1 in a new month); the counter lives in the
# buildsystem's local/ (not in git, kept by make clean). /usr/share/evo/version
# holds "YY.MM.build YYYYMMDDHHMM": the version and the date of the build,
# which the update module compares (package/evo/backend/evo-update.mk)
EVO_BUILD_COUNTER = $(LOCAL_DIR)/evo-build

# satellites.xml, cables.xml and terrestrial.xml for the channel scan, fetched
# anew on every build: OpenPLi's tuxbox-xml (satellites regenerated daily from
# lyngsat), else oe-alliance's tuxbox-common (both enigma2's format, as
# neutrino's); evo reads them from /usr/share/evo before neutrino's in
# /var/tuxbox/config. Offline the last fetched copies in $(DL_DIR) are taken.
EVO_SCAN_XML = satellites cables terrestrial
EVO_SCAN_XML_SITES = \
	https://raw.githubusercontent.com/OpenPLi/tuxbox-xml/master/xml \
	https://raw.githubusercontent.com/oe-alliance/oe-alliance-tuxbox-common/master/src

define EVO_SCAN_XML_INSTALL
	for x in $(EVO_SCAN_XML); do \
		f=$(DL_DIR)/evo-$$x.xml; \
		for u in $(EVO_SCAN_XML_SITES); do \
			if curl -sfL --connect-timeout 15 --max-time 120 -o $$f.tmp $$u/$$x.xml \
			   && grep -q "<$$x" $$f.tmp \
			   && grep -q '<transponder' $$f.tmp; then \
				mv -f $$f.tmp $$f; \
				echo "evo: $$x.xml from $$u"; \
				break; \
			fi; \
		done; \
		rm -f $$f.tmp; \
		test -s $$f || { echo "evo: no $$x.xml" >&2; exit 1; }; \
		$(INSTALL_DATA) -D $$f $(TARGET_datadir)/evo/$$x.xml || exit 1; \
	done
endef

define EVO_INSTALL_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(EVO_SRC_DIR)/backend $(EVO_MAKE_OPTS) install DESTDIR=$(TARGET_DIR)
	rm -rf $(TARGET_datadir)/evo/ui
	$(INSTALL) -d $(TARGET_datadir)/evo/ui
	cp -a $(EVO_SRC_DIR)/ui/build/. $(TARGET_datadir)/evo/ui/
	$(EVO_SCAN_XML_INSTALL)
	M=$$(date +%y.%m); set -- $$(cat $(EVO_BUILD_COUNTER) 2>/dev/null); \
		if [ "$$1" = "$$M" ]; then N=$$(($$2 + 1)); else N=1; fi; \
		echo "$$M $$N" > $(EVO_BUILD_COUNTER); \
		echo "$$M.$$N $$(date +%Y%m%d%H%M)" > $(TARGET_datadir)/evo/version
	$(INSTALL_EXEC) -D $(EVO_SRC_DIR)/dist/evo.sh $(TARGET_bindir)/evo.sh
	$(INSTALL_DATA) -D $(EVO_SRC_DIR)/dist/evo.lua $(SHARE_PLUGINS)/evo.lua
	$(INSTALL_DATA) -D $(EVO_SRC_DIR)/dist/evo.cfg $(SHARE_PLUGINS)/evo.cfg
endef

evo: | $(TARGET_DIR)
	$(call generic-package,$(PKG_NO_EXTRACT) $(PKG_NO_PATCHES))

# -----------------------------------------------------------------------------

# 'make evo-ipk': evo as add-on for opkg (package/pkg-ipk.mk), for images
# without it, packed once for all armboxes (NI_OPKG_GROUP_BOXTYPE): evod looks at the
# box at run time, and so do its browser (package/wpebackend-stb) and
# evo-grab, which come as add-ons of their own, WPE WebKit with them.
EVO_IPK_GROUP = BOXTYPE
EVO_IPK_DEPENDENCIES = evo-browser, evo-grab
evo-ipk: evo-browser-ipk evo-grab-ipk
# evo first: it counts the build, and the version of the add-ons is read when
# their recipes are expanded
evo-ipk evo-browser-ipk evo-grab-ipk: evo

# YY.MM.build of the last build (/usr/share/evo/version)
EVO_INSTALLED_VERSION = $(shell awk 'NF > 1 { print $$1 }' $(TARGET_datadir)/evo/version 2>/dev/null)
# evo-browser and evo-grab are packed for the image before evo is installed:
# the last build of the counter then
EVO_IPK_VERSION = $(or $(EVO_INSTALLED_VERSION),$(shell awk 'NF > 1 { print $$1 "." $$2 }' $(EVO_BUILD_COUNTER) 2>/dev/null),0)
EVO_IPK_SECTION = neutrino-plugin
EVO_IPK_DESCRIPTION = evo, a receiver interface in place of neutrino

# files/evo.postinst: what images from before start-app need to start evo (as
# evo-update) and the GL driver's EGL/GLES names; evo.prerm refuses while evo
# runs, evo.postrm lets the box start neutrino again
