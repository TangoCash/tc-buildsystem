#!/bin/sh
#
# RetroArch on the box. neutrino starts it as game plugin (plugins/retroarch.so,
# a link to this script): it stops reading the remote and leaves its OSD alone
# until the plugin returns, then paints again. By hand, arguments are passed
# on to RetroArch in place of --menu.

DATA=/usr/share/libretro

# the libretro directory (games, settings, saves): on the disk if there is
# one, else in the flash
if grep -q ' /media/sda1 ' /proc/mounts; then
	BASE=/media/sda1/libretro
else
	BASE=/var/tuxbox/libretro
fi
CFG=$BASE/cfg/retroarch.cfg

for d in roms cfg cfg/remaps saves states system screenshots playlists downloads; do
	mkdir -p $BASE/$d
done
# RetroArch's own directories (~/.config/retroarch) there too
export HOME=$BASE
mkdir -p /tmp/retroarch
[ -e $CFG ] || sed "s|@BASE@|$BASE|g" $DATA/retroarch.cfg > $CFG

# live TV off: the picture would show through, its sound mix in
playback=$(wget -q -O- 'http://127.0.0.1/control/zapto?statusplayback')
[ "$playback" = 1 ] && wget -q -O /dev/null 'http://127.0.0.1/control/zapto?stopplayback'
# neutrino's OSD off (fb0 cleared): above the game on NXPL, the game's
# framebuffer itself on Mali and V3D
cat /dev/zero > /dev/fb0 2>/dev/null

# a thread stack of 1 MB, not 8: libudev-zero up to 1.0.3 starts one thread
# per device node to enumerate them (several hundred on the Broadcom boxes),
# runs out of address space and crashes (fixed in 1.0.4; older images)
ulimit -s 1024

if [ $# -gt 0 ]; then
	/usr/bin/retroarch --config $CFG "$@"
else
	/usr/bin/retroarch --config $CFG --menu
fi > /tmp/retroarch.log 2>&1

cat /dev/zero > /dev/fb0 2>/dev/null
[ "$playback" = 1 ] && wget -q -O /dev/null 'http://127.0.0.1/control/zapto?startplayback'
exit 0
