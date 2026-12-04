
# ---- does the image have what the browser needs? ----------------------------
#
# Added to the update's preinstall.sh by openhbbtvbrowser-update.mk. The update
# leaves out the libraries every image has; ctrl/requires.txt says which the
# browser takes from the image and in which version:
#   lib <path> <file>   <path> exists, the file it points to is <file> or newer
#                       (libfoo.so.1.2.3: the numbers after .so compared)
#   ver <path> <name>   the library <path> provides the symbol version <name>
#                       (GLIBC_2.34, GLIBCXX_3.4.32, ...)
#   str <path> <text>   <path> contains <text> (functions of neutrino)
# install.sh does not look at the exit code of preinstall.sh: when something
# is missing, nothing of the update is left to install, and postinstall.sh
# says so instead.

update_dir=$1/temp_inst
update_log=/tmp/openhbbtvbrowser-update.log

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

missing=""
while read kind path arg; do
	case "$kind" in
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

if [ -n "$missing" ]; then
	{
		echo "HbbTV-Browser nicht installiert, dem Image fehlt:$missing"
	} | tee $update_log
	rm -rf "$update_dir/inst"
	cat > "$update_dir/ctrl/postinstall.sh" <<-EOF
		#!/bin/sh
		wget -q -O /dev/null 'http://localhost/control/message?popup=HbbTV-Browser%20nicht%20installiert:%20das%20Image%20ist%20zu%20alt.%20Details%20in%20$update_log'
	EOF
	chmod 0755 "$update_dir/ctrl/postinstall.sh"
	exit 1
fi
# ------------------------------------------------------------------------------

