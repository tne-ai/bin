#!/usr/bin/env bash
## vim: set noet ts=4 sw=4:
##
## Copy EXIF, GPS and dates from the RAW to the exports darktable made from it
## darktable HEIC/AVIF/JXL exports lose the camera metadata. Each export is
## matched to its RAW by basename, in the export's folder and then its parent
## (so a darktable_exported/ subfolder works).
##@author Rich Tong
##@returns 0 on success, 1 if exiftool is missing, 2 if any GPS is missing
#
set -ueo pipefail && SCRIPTNAME="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR=${SCRIPT_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}
DEBUGGING="${DEBUGGING:-false}"
VERBOSE="${VERBOSE:-false}"
DRY_RUN="${DRY_RUN:-false}"
FORCE="${FORCE:-false}"
OVERWRITE="${OVERWRITE:-false}"
RAW_EXTS="${RAW_EXTS:-ARW,NEF,CR2,CR3,DNG,RAF,ORF,RW2}"
TO_EXTS="${TO_EXTS:-heic,heif,avif,jxl}"

OPTIND=1
export FLAGS="${FLAGS:-""}"

while getopts "hdvnfoe:t:" opt; do
	case "$opt" in
	h)
		cat <<-EOF
			Copy EXIF, GPS and dates from the RAW to its darktable exports
			    usage: $SCRIPTNAME [ flags ] [ directory ... ]
			    flags:
			        -h help
			        -d $($DEBUGGING && echo "no ")debugging
			        -v $($VERBOSE && echo "not ")verbose
			        -n $($DRY_RUN && echo "no ")dry run (audit only, change nothing)
			        -f $($FORCE && echo "do not ")force copy even if the export has a date and GPS
			        -o $($OVERWRITE && echo "do not ")overwrite in place (no *_original backups)
			        -e RAW extensions, comma separated (default: $RAW_EXTS)
			        -t export extensions, comma separated (default: $TO_EXTS)

			Directories are searched recursively, default is the current directory.
			The RAW is found by basename in the export's folder, then its parent.
			Also sets the file created and modified dates to the shot date.

			Prints counts of copied, NO-RAW, RAW-NO-GPS and EXPORT-NO-GPS.
			Exits 2 if any GPS is missing so a shell script can notice.
		EOF
		exit 0
		;;
	d)
		# invert the variable when flag is set
		DEBUGGING="$($DEBUGGING && echo false || echo true)"
		export DEBUGGING
		;;
	v)
		VERBOSE="$($VERBOSE && echo false || echo true)"
		export VERBOSE
		if $VERBOSE; then export FLAGS+=" -v "; fi
		;;
	n)
		DRY_RUN="$($DRY_RUN && echo false || echo true)"
		export DRY_RUN
		;;
	f)
		FORCE="$($FORCE && echo false || echo true)"
		export FORCE
		;;
	o)
		OVERWRITE="$($OVERWRITE && echo false || echo true)"
		export OVERWRITE
		;;
	e)
		RAW_EXTS="$OPTARG"
		;;
	t)
		TO_EXTS="$OPTARG"
		;;
	*)
		echo "no flag -$opt"
		;;
	esac
done
shift $((OPTIND - 1))
# shellcheck disable=SC1091
if [[ -e "$SCRIPT_DIR/include.sh" ]]; then source "$SCRIPT_DIR/include.sh"; fi
source_lib lib-util.sh

if $DEBUGGING; then set -x; fi

if ! command -v exiftool >/dev/null 2>&1; then
	echo "$SCRIPTNAME: exiftool not found, install it with: brew install exiftool" >&2
	exit 1
fi

# usage: tag FILE TAG ; prints the value or nothing
tag() {
	exiftool -s3 -m "-$2" "$1" 2>/dev/null || true
}

# usage: find_raw EXPORT ; prints the matching RAW path or nothing
find_raw() {
	local dir base ext cand IFS=,
	dir="$(dirname "$1")"
	base="$(basename "${1%.*}")"
	for d in "$dir" "$(dirname "$dir")"; do
		for ext in $RAW_EXTS; do
			for cand in "$d/$base.$ext" "$d/$base.$(echo "$ext" | tr '[:upper:]' '[:lower:]')"; do
				if [[ -f "$cand" ]]; then
					echo "$cand"
					return 0
				fi
			done
		done
	done
	return 0
}

copied=0 skipped=0
no_raw=() raw_no_gps=() export_no_gps=()

find_args=()
IFS=, read -r -a exts <<<"$TO_EXTS"
for e in "${exts[@]}"; do
	[[ ${#find_args[@]} -gt 0 ]] && find_args+=(-o)
	find_args+=(-iname "*.$e")
done

if [[ $# -eq 0 ]]; then set -- "$PWD"; fi

while IFS= read -r -d '' export_file; do
	raw="$(find_raw "$export_file")"
	if [[ -z "$raw" ]]; then
		no_raw+=("$export_file")
		continue
	fi
	raw_gps="$(tag "$raw" GPSLatitude)"
	[[ -z "$raw_gps" ]] && raw_no_gps+=("$raw")

	have_date="$(tag "$export_file" DateTimeOriginal)"
	have_gps="$(tag "$export_file" GPSLatitude)"
	if ! $FORCE && [[ -n "$have_date" ]] && { [[ -n "$have_gps" ]] || [[ -z "$raw_gps" ]]; }; then
		log_verbose "skip $export_file (already has date)"
		skipped=$((skipped + 1))
	elif $DRY_RUN; then
		log_verbose "would copy $raw -> $export_file"
	else
		log_verbose "copy $raw -> $export_file"
		ow=()
		if $OVERWRITE; then ow=(-overwrite_original); fi
		exiftool -q -m "${ow[@]+"${ow[@]}"}" -tagsfromfile "$raw" \
			-exif:all -gps:all -xmp:all \
			--Orientation --ExifImageWidth --ExifImageHeight \
			--ThumbnailImage --PreviewImage --IFD1:all \
			'-FileCreateDate<DateTimeOriginal' '-FileModifyDate<DateTimeOriginal' \
			"$export_file"
		copied=$((copied + 1))
	fi

	# the export must have GPS afterwards when the RAW had it (dry run audits the current file)
	if [[ -n "$raw_gps" && -z "$(tag "$export_file" GPSLatitude)" ]]; then
		export_no_gps+=("$export_file")
	fi
done < <(find "$@" -type f \( "${find_args[@]}" \) -print0)

echo "copied: $copied"
echo "skipped: $skipped"
echo "NO-RAW: ${#no_raw[@]}"
echo "RAW-NO-GPS: ${#raw_no_gps[@]}"
echo "EXPORT-NO-GPS: ${#export_no_gps[@]}"
for f in ${no_raw[@]+"${no_raw[@]}"}; do echo "NO-RAW $f"; done
for f in ${raw_no_gps[@]+"${raw_no_gps[@]}"}; do echo "RAW-NO-GPS $f"; done
for f in ${export_no_gps[@]+"${export_no_gps[@]}"}; do echo "EXPORT-NO-GPS $f"; done

if [[ ${#raw_no_gps[@]} -gt 0 || ${#export_no_gps[@]} -gt 0 ]]; then exit 2; fi
