# ---- the GL driver under the names RetroArch links ---------------------------
#
# Added to postinstall.sh by retroarch-update.mk (files/retroarch.postinst
# does the same for the add-on). RetroArch needs libEGL.so.1 and
# libGLESv2.so.2; the Mali and Edision drivers have them, the Broadcom
# images (hd5x, Vu+) only where package/libgles was in the image: there they
# go to libv3ddriver.so, as libgles links them (as wpe-browser's gl-links.sh).
for l in libEGL.so.1 libGLESv2.so.2; do
	if [ ! -e /usr/lib/$l ] && [ -e /usr/lib/libv3ddriver.so ]; then
		ln -sf libv3ddriver.so /usr/lib/$l
	fi
done
# ------------------------------------------------------------------------------
