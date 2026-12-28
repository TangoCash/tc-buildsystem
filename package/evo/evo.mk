################################################################################
#
# evo - the packages of evo
#
################################################################################

# evo, a receiver interface of its own (source/evo), in these packages, as
# package/qt5 groups its modules:
#   backend/  evo: evod, its modules, the interface, start_evo, the neutrino
#             plugin; evo-update (the addon .bin with all of evo)
#   browser/  evo-browser: the window the interface runs in (WPE WebKit)
#   grab/     evo-grab: screenshots
#   image/    what 'make evo image' and 'make neutrino evo-dual image' put
#             into the image
# files/ is the evo package's (PKG_FILES_DIR of evo: the scripts of its
# add-on, those evo-update puts into its .bin).
include $(sort $(wildcard package/evo/*/*.mk))
