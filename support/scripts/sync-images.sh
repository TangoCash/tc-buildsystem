#!/bin/bash
#
# sync-images.sh IMAGE_DIR SITE DEST [RSYNC]
#
# Puts the newest image of each list in IMAGE_DIR (<snapshot>-<box>.txt:
# <url>/<image> <version> <md5> <description>) to DEST, a directory or
# <user>@<host>:<directory>, which is SITE for the boxes: the image the last
# line of the list names, what was built with it (_usb.zip, ...) and the
# list with that line alone. Older images of the same name there go; those
# of other boxes stay. A list whose last line is not below SITE, or whose
# image is not there or does not have the checksum, is left out.

set -u
shopt -s nullglob

[ $# -ge 3 ] || { echo "usage: ${0##*/} IMAGE_DIR SITE DEST [RSYNC]" >&2; exit 2; }
dir=$1
site=${2%/}
dest=${3%/}
rsync=${4:-rsync}

stage=$(mktemp -d) || exit 1
trap 'rm -r -- "$stage"' EXIT

rules=()
rc=0
for list in "$dir"/*.txt; do
	line=$(grep . "$list" | tail -n 1)
	url=${line%% *}
	image=${url##*/}
	md5=$(echo "$line" | cut -d' ' -f3)

	if [ "$url" != "$site/$image" ]; then
		echo "${list##*/}: not for $site, left out"
		continue
	fi
	if [ ! -f "$dir/$image" ] || [ "$(md5sum < "$dir/$image" | cut -d' ' -f1)" != "$md5" ]; then
		echo "${list##*/}: $image is missing or does not fit the checksum" >&2
		rc=1
		continue
	fi

	# ni202701-202701021200-arm-hd51-multi.tgz: what is made with it has
	# the time of its own start, so the newest of each kind
	name=${image%.*}
	name=${name#*-*-}
	declare -A newest=()
	# the e4hdultra has one for its 8 GB flash too: arm-e4hdultra_8gb-...
	box=$(echo "$name" | cut -d- -f1,2)
	name8=${box}_8gb${name#"$box"}
	for f in "$dir"/ni*-*-"$name".* "$dir"/ni*-*-"$name"_* "$dir"/ni*-*-"$name8"_*; do
		kind=${f##*/}
		kind=${kind#*-*-}
		if [ -z "${newest[$kind]:-}" ] || [ "$f" -nt "${newest[$kind]}" ]; then
			newest[$kind]=$f
		fi
	done
	newest[${image#*-*-}]=$dir/$image
	for f in "${newest[@]}"; do
		# not one of a build before
		if [ "$f" = "$dir/$image" ] || [ ! "$f" -ot "$dir/$image" ]; then
			ln -s "$(realpath "$f")" "$stage/"
		fi
	done
	unset newest

	echo "$line" > "$stage/${list##*/}"
	rules+=("--filter=R /ni*-*-$name.*" "--filter=R /ni*-*-${name}_*"
		"--filter=R /ni*-*-${name8}_*")
	echo "${list##*/}: $image"
done

[ ${#rules[@]} -gt 0 ] || { echo "${0##*/}: no image for $site" >&2; exit 1; }

# R: may be deleted there, P: everything else stays
"$rsync" -rtL --chmod=D755,F644 --mkpath --delay-updates --delete-after \
	"${rules[@]}" "--filter=P *" "$stage/" "$dest/" || exit 1
exit $rc
