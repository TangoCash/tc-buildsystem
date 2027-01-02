#
# set up image environment for other makefiles
#
# -----------------------------------------------------------------------------

# Debug image
DEBUG ?= no

# Personalized image, see 'make personalized-image'
PERSONALIZE ?= no

# Versioning
GITTAG = $(call lazy-once,GITTAG,$$(shell git tag -l --sort=version:refname "NI-*" | tail -n1))
GITREV = $(call lazy-once,GITREV,$$(shell git rev-list $(GITTAG)..HEAD --count))

# *Must* be a four-digit number, the year (YYYY)
IMAGE_VERSION_MAJOR = 2027
# *Must* be a two-digit number, the month (MM)
IMAGE_VERSION_MINOR = 01
IMAGE_VERSION_MICRO = $(GITREV)

IMAGE_VERSION = $(IMAGE_VERSION_MAJOR).$(IMAGE_VERSION_MINOR).$(IMAGE_VERSION_MICRO)

# Release date
# fixed on first use, so all names and files of one make run match
IMAGE_DATE = $(call lazy-once,IMAGE_DATE,$$(shell date +%Y%m%d%H%M))

# The files of the rootfs belong to the user who built them: what goes
# onto the box gives them to root, whose they are there
TAR_ROOT_OWNER = --owner=0 --group=0 --numeric-owner

# The interface of the image, by what is named beside 'image':
#   make image                     neutrino
#   make evo image                 evo: evo alone, without neutrino
#   make neutrino evo-dual image   dual: neutrino, and evo to switch to
# (package/evo/image/evo-image.mk). It is handed on to every make below this
# one; empty without an image target: 'make rootfs' takes TARGET_DIR as it is.
ifeq ($(origin IMAGE_GUI),undefined)
  ifneq ($(filter image %-image images %-images,$(MAKECMDGOALS)),)
    ifneq ($(filter evo-dual,$(MAKECMDGOALS)),)
      IMAGE_GUI = dual
    else ifneq ($(filter evo,$(MAKECMDGOALS)),)
      IMAGE_GUI = $(if $(filter neutrino,$(MAKECMDGOALS)),dual,evo)
    else
      IMAGE_GUI = neutrino
    endif
  endif
endif
ifneq ($(filter-out neutrino evo dual,$(IMAGE_GUI)),)
  $(error IMAGE_GUI = $(IMAGE_GUI) is not possible; it is neutrino, evo or dual)
endif
export IMAGE_GUI

# what the names and descriptions of an image tell about its interface
ifeq ($(IMAGE_GUI),evo)
  IMAGE_GUI_TAG  = -evo
  IMAGE_GUI_DESC = [evo]
  IMAGE_DIR     := $(STAGING_DIR)/images/evo
else ifeq ($(IMAGE_GUI),dual)
  IMAGE_GUI_TAG  = $(NEUTRINO_FLAVOUR_TAG)-evo
  IMAGE_GUI_DESC = $(NEUTRINO_FLAVOUR_DESC)[evo]
else
  IMAGE_GUI_TAG  = $(NEUTRINO_FLAVOUR_TAG)
  IMAGE_GUI_DESC = $(NEUTRINO_FLAVOUR_DESC)
endif

# Image names; the interface goes behind the suffix
IMAGE_PREFIX = ni$(IMAGE_VERSION_MAJOR)$(IMAGE_VERSION_MINOR)-$(IMAGE_DATE)
IMAGE_SUFFIX = $(BOXTYPE_SC)-$(BOXMODEL)
IMAGE_NAME   = $(IMAGE_PREFIX)-$(IMAGE_SUFFIX)$(IMAGE_GUI_TAG)

# Image type
# Release    = 0
# Beta       = 1
# Nightly    = 2
# Selfmade   = 9
IMAGE_TYPE  ?= 9

IMAGE_VERSION_STRING = $(IMAGE_TYPE)$(IMAGE_VERSION_MAJOR)$(IMAGE_VERSION_MINOR)$(IMAGE_DATE)

# JFFS2-Summary
IMAGE_SUMMARIZE = yes

# newimage-flag
IMAGE_NEW = no

# Beta/Release Server
NI_SERVER = http://neutrino-images.de/neutrino-images
ifeq ($(IMAGE_TYPE),0)
  # Release
  NI_SUBDIR = release
  IMAGE_SNAPSHOT = release
else ifeq ($(IMAGE_TYPE),1)
  # Beta
  NI_SUBDIR = beta
  IMAGE_SNAPSHOT = beta
else ifeq ($(IMAGE_TYPE),2)
  # Nightly
  NI_SUBDIR = nightly
  IMAGE_SNAPSHOT = nightly
else
  # Selfmade; just for compatibility; not needed for our builds
  NI_SUBDIR = selfmade
  IMAGE_SNAPSHOT = selfmade
endif

# Saturday nightlies
BUILD_DOW = $(shell date +%u)
BUILD_DAY =
ifeq ($(BUILD_DOW)-$(IMAGE_SNAPSHOT),6-nightly)
  BUILD_DAY = saturday
endif

ifeq ($(BOXTYPE),$(filter $(BOXTYPE),coolstream))
  IMAGE_DESC ="$(BOXNAME) [$(IMAGE_SUFFIX)][$(BOXSERIES)]$(IMAGE_GUI_DESC) $(shell echo $(BUILD_DAY) $(IMAGE_SNAPSHOT) | sed 's/.*/\u&/')"
else
  IMAGE_DESC ="$(BOXNAME) [$(IMAGE_SUFFIX)]$(IMAGE_GUI_DESC) $(shell echo $(BUILD_DAY) $(IMAGE_SNAPSHOT) | sed 's/.*/\u&/')"
endif

IMAGE_SITE = $(NI_SERVER)/$(NI_SUBDIR)
IMAGE_MD5FILE = $(IMAGE_SNAPSHOT)-$(IMAGE_SUFFIX)$(IMAGE_GUI_TAG)$(IMAGE_LAYOUT_OTHER).txt

# Images of a flavour other than ni, published by oneself: the lists for the
# online update in their /var/etc/update.urls, and where 'make sync-images'
# (make/ni.mk) puts images and lists, a directory or as rsync takes it,
# <user>@<host>:<directory>. Set in Makefile.local, with IMAGE_SITE; an
# example is in support/Makefile.example.
UPDATE_URLS ?=
IMAGE_SYNC_DIR ?=

# where 'make nightlies' (make/ni.mk) puts the images and the opkg feeds on
# the server: the images below NI_SUBDIR, a copy of them in BACKUP_DIR, the
# feeds pkg-addons and pkg-image (as in STAGING_DIR) below PKG_FEED_DIR,
# which is BS_PACKAGE_OPKG_FEED_URL; PKG_FEED_DIR may be on another host, as
# rsync takes it: <user>@<host>:<directory>
DIST_DIR     ?= $${HOME}/$(NI_SUBDIR)
BACKUP_DIR   ?= $(DIST_DIR)/backup/$(shell date +%Y%m%d)
PKG_FEED_DIR ?= $${HOME}/pkg-feed

# layout of the image: the hd5x boxes may choose (config.local or the command
# line set IMAGE_LAYOUT = single or subdirboot), the hd6x and multibox boxes
# always boot from a subdirectory, the others know only a single image
ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd51 bre2ze4k h7))
  IMAGE_LAYOUT ?= subdirboot
  # a list of its own, so an online update does not change the layout
  IMAGE_LAYOUT_OTHER = $(if $(filter single,$(IMAGE_LAYOUT)),-single)
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),e4hdultra protek4k))
  IMAGE_LAYOUT ?= single
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),hd60 hd61 multibox multiboxse))
  ifeq ($(IMAGE_LAYOUT),single)
    $(error IMAGE_LAYOUT = single is only possible on the hd5x boxes (hd51 bre2ze4k h7 e4hdultra protek4k), not on $(BOXMODEL))
  endif
  IMAGE_LAYOUT ?= subdirboot
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),osmini4k osmio4k osmio4kplus))
  # four partition pairs (kernelN, rootfsN) as in oe-alliance; the Edision
  # kernel has no subdirboot initramfs
  ifeq ($(IMAGE_LAYOUT),subdirboot)
    $(error IMAGE_LAYOUT = subdirboot is not possible on $(BOXMODEL))
  endif
  IMAGE_LAYOUT ?= single
else
  IMAGE_LAYOUT ?= single
endif

# name of the flash image files: the layout goes behind the image name
ifeq ($(IMAGE_LAYOUT),subdirboot)
  IMAGE_LAYOUT_TAG = multi
else
  IMAGE_LAYOUT_TAG = single
endif
IMAGE_FILE_NAME = $(IMAGE_NAME)-$(IMAGE_LAYOUT_TAG)

IMAGE_BUILD_DIR = $(BUILD_DIR)/image-build

ifeq ($(BOXMODEL),$(filter $(BOXMODEL),vusolo4k vuduo4k vuduo4kse vuultimo4k vuzero4k vuuno4k vuuno4kse vuduo))
  IMAGE_SUBDIR = $(subst vu,vuplus/,$(BOXMODEL))
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),h7))
  IMAGE_SUBDIR = zgemma/$(BOXMODEL)
else ifeq ($(BOXMODEL),$(filter $(BOXMODEL),e4hdultra))
  IMAGE_SUBDIR = e4hd
else
  IMAGE_SUBDIR = $(BOXMODEL)
endif
