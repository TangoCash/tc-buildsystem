################################################################################
#
# evo-image
#
################################################################################

# The images with evo (IMAGE_GUI, make/environment-image.mk):
#
#   make evo image                 evo alone: no neutrino, no plugins and
#                                  nothing else only neutrino uses; init
#                                  starts evo
#   make neutrino evo-dual image   neutrino and evo; the box starts neutrino,
#                                  "Zu evo wechseln" switches over
#
# 'make image' has neutrino alone, evo comes with 'make evo-update'.
# 'image' builds what belongs to it itself (make/ni.mk). TARGET_DIR may hold
# both from earlier builds: the root filesystem is installed without the
# packages of the other (rootfs-ipk in make/target-rootfs.mk).

# evo beside neutrino: named with 'image' it makes the image one with both
evo-dual: evo

PHONY += evo-dual

# -----------------------------------------------------------------------------

# packages that only serve neutrino: its plugins (the games of RetroArch are
# one too), its web interface, the modules of its Lua and Python scripts, its
# drivers for LCDs; % is any part of a name. Lua itself stays, for xupnpd.
EVO_IMAGE_WITHOUT ?= \
	neutrino neutrino-bin neutrino-plugins libstb-hal links \
	doscam-webif-skin logo-addon \
	graphlcd-base lcd4linux \
	lua-cjson lua-curl luaexpat lua-feedparser luajson luaposix \
	preact preact-router htm hls-js mpegts-js qrcode-generator swagger-ui \
	python3 python-% \
	retroarch retroarch-% retrolib libretro-%

# the packages the image does not have; none left out with both
ROOTFS_WITHOUT = $(strip $(if $(filter evo,$(IMAGE_GUI)),$(EVO_IMAGE_WITHOUT),\
	$(if $(filter dual,$(IMAGE_GUI)),-,evo evo-browser evo-grab)))

# start-app runs evo where nothing else is set, as there is no neutrino; the
# channel logos stay where their package has them, evo looks there too. The
# boot logo goes: showiframe and the picture come with neutrino's packages
define ROOTFS_START_EVO
	$(SED) 's|^DEFAULT=neutrino$$|DEFAULT=evo|' $(ROOTFS_DIR)$(sysconfdir)/init.d/start-app
	grep -q '^DEFAULT=evo$$' $(ROOTFS_DIR)$(sysconfdir)/init.d/start-app
	grep -q '^[^#].*/start-app' $(ROOTFS_DIR)$(sysconfdir)/inittab
	$(SED) '/^# show bootlogo/d; /^showiframe\.sh /d' $(ROOTFS_DIR)$(sysconfdir)/init.d/rcS
	test ! -e $(ROOTFS_DIR)$(bindir)/neutrino
	test -x $(ROOTFS_DIR)$(bindir)/evod
	test -x $(ROOTFS_DIR)$(bindir)/evo.sh
endef
