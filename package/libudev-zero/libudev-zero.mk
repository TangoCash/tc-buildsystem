################################################################################
#
# libudev-zero
#
################################################################################

# 1.0.4: udev_enumerate no longer starts a thread per device node (up to
# 1.0.3 they ran out of address space on boxes with several hundred nodes,
# and joining the ones never started crashed, e.g. RetroArch's udev input);
# 1.0.5 builds with meson
LIBUDEV_ZERO_VERSION = 1.0.4
LIBUDEV_ZERO_DIR = libudev-zero-$(LIBUDEV_ZERO_VERSION)
LIBUDEV_ZERO_SOURCE = libudev-zero-$(LIBUDEV_ZERO_VERSION).tar.gz
LIBUDEV_ZERO_SITE = $(call github,illiliti,libudev-zero,$(LIBUDEV_ZERO_VERSION))

LIBUDEV_ZERO_MAKE_ENV = \
	$(TARGET_CONFIGURE_ENV)

LIBUDEV_ZERO_MAKE_OPTS = \
	PREFIX=$(prefix)

libudev-zero: | $(TARGET_DIR)
	$(call generic-package)
