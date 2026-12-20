
# ---- is the update for this box, does the image have what it needs? ---------
#
# Added to the update's preinstall.sh by wpe-browser-update.mk. ctrl/requires.txt
# names the boxes the update is for (one GLES driver family) and what the
# browser takes from the image, as the update leaves out the libraries every
# image has:
#   box <model>         a box the update is for (box_model of /.version)
#   lib <path> <file>   <path> exists, the file it points to is <file> or newer
#                       (libfoo.so.1.2.3: the numbers after .so compared)
#   ver <path> <name>   the library <path> provides the symbol version <name>
#                       (GLIBC_2.34, GLIBCXX_3.4.32, ...)
#   str <path> <text>   <path> contains <text> (functions of neutrino)
# install.sh does not look at the exit code of preinstall.sh: when the box is
# another or something is missing, nothing of the update is left to install,
# and postinstall.sh says so instead.

update_dir=$1/temp_inst
update_log=/tmp/wpe-browser-update.log

# $1 >= $2, both dotted numbers
version_ge()
{
	a=$1
	b=$2
	while [ -n "$a$b" ]; do
		x=${a%%.*}; [ "$a" = "$x" ] && a= || a=${a#*.}
		y=${b%%.*}; [ "$b" = "$y" ] && b= || b=${b#*.}
		x=${x:-0}
		y=${y:-0}
		case "$x$y" in
			*[!0-9]*)
				[ "$x" = "$y" ] || return 1
				continue
			;;
		esac
		[ "$x" -gt "$y" ] && return 0
		[ "$x" -lt "$y" ] && return 1
	done
	return 0
}

# nothing of the update is installed; $1 into the log, $2 the popup (url-encoded)
refuse()
{
	echo "$1" | tee $update_log
	rm -rf "$update_dir/inst"
	cat > "$update_dir/ctrl/postinstall.sh" <<-EOF
		#!/bin/sh
		wget -q -O /dev/null 'http://localhost/control/message?popup=WPE-Browser%20nicht%20installiert:%20$2.%20Details%20in%20$update_log'
	EOF
	chmod 0755 "$update_dir/ctrl/postinstall.sh"
	exit 1
}

box=$(sed -n 's/^box_model=//p' /.version 2>/dev/null)
[ -n "$box" ] || box=$(cat /proc/stb/info/model 2>/dev/null)

boxes=""
missing=""
while read kind path arg; do
	case "$kind" in
		box)
			boxes="$boxes $path"
		;;
		lib)
			if [ ! -e "$path" ]; then
				missing="$missing
$path fehlt"
				continue
			fi
			real=$(readlink -f "$path")
			real=${real##*/}
			have=${real#*.so}
			want=${arg#*.so}
			version_ge "${have#.}" "${want#.}" || missing="$missing
$path ist $real, gebraucht $arg"
		;;
		ver|str)
			if [ ! -e "$path" ] || ! grep -qF "$arg" "$path"; then
				missing="$missing
$path ohne $arg"
			fi
		;;
	esac
done < "$update_dir/ctrl/requires.txt"

case " $boxes " in
	*" $box "*)
	;;
	*)
		refuse "WPE-Browser nicht installiert: das Update ist für${boxes}, diese Box ist ${box:-unbekannt}" \
			"das%20Update%20ist%20nicht%20f%C3%BCr%20diese%20Box"
	;;
esac

[ -z "$missing" ] || refuse "WPE-Browser nicht installiert, dem Image fehlt:$missing" \
	"das%20Image%20ist%20zu%20alt"
# ------------------------------------------------------------------------------
