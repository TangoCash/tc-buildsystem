
# ---- the GL driver under the names WebKit opens -------------------------------
#
# Added to postinstall.sh by wpe-browser-update.mk (files/wpe-browser.postinst
# does the same for the add-on). libepoxy opens libEGL.so.1 and libGLESv2.so.2;
# the Mali and Edision drivers have them, the Broadcom images (hd5x, Vu+) only
# where package/libgles was in the image: there they go to libv3ddriver.so,
# as libgles links them.
for l in libEGL.so.1 libGLESv2.so.2; do
	if [ ! -e /usr/lib/$l ] && [ -e /usr/lib/libv3ddriver.so ]; then
		ln -sf libv3ddriver.so /usr/lib/$l
	fi
done
# ------------------------------------------------------------------------------
