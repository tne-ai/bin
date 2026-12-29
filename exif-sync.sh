#!/usr/bin/env bash
## vim: set noet ts=4 sw=4:
##
## Sync EXIF between a RAW (.ARW) and its HEIF/JPG exports, detect conflicts
## darktable exports lose the camera metadata. Each export is matched to its
## RAW by basename, in the export's folder and then its parent (so a
## darktable_exported/ subfolder works). Date, GPS and camera are compared
## across the RAW and every export: missing values are filled, differing
## values are reported as conflicts. The RAW is never written.
##@author Rich Tong
##@returns 0 if in sync, 1 if exiftool is missing, 2 on conflict or no GPS
#
set -ueo pipefail && SCRIPTNAME="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR=${SCRIPT_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}
DEBUGGING="${DEBUGGING:-false}"
VERBOSE="${VERBOSE:-false}"
DRY_RUN="${DRY_RUN:-false}"
FORCE="${FORCE:-false}"
OVERWRITE="${OVERWRITE:-false}"
RAW_EXTS="${RAW_EXTS:-ARW,NEF,CR2,CR3,DNG,RAF,ORF,RW2}"
TO_EXTS="${TO_EXTS:-heic,heif,avif,jxl,jpg,jpeg}"

OPTIND=1
export FLAGS="${FLAGS:-""}"

while getopts "hdvnfoe:t:" opt; do
	case "$opt" in
	h)
		cat <<-EOF
			Sync EXIF between a RAW and its HEIF/JPG exports, detect conflicts
			    usage: $SCRIPTNAME [ flags ] [ directory ... ]
			    flags:
			        -h help
			        -d $($DEBUGGING && echo "no ")debugging
			        -v $($VERBOSE && echo "not ")verbose
			        -n $($DRY_RUN && echo "no ")dry run (report only, change nothing)
			        -f $($FORCE && echo "do not ")force: on conflict the RAW wins (else first file with a value)
			        -o $($OVERWRITE && echo "do not ")overwrite in place (no *_original backups)
			        -e RAW extensions, comma separated (default: $RAW_EXTS)
			        -t export extensions, comma separated (default: $TO_EXTS)

			Directories are searched recursively, default is the current directory.
			The RAW is found by basename in the export's folder, then its parent.
			Compares shot date, GPS (to about 10 m) and camera make and model.
			Missing values are filled from the RAW (or another file). The RAW is
			never written. Differing values are a CONFLICT, left alone unless -f.
			Filling a date also sets the file created and modified dates.

			Exits 2 on an unresolved conflict or when no file in a group has GPS.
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

# usage: find_raw EXPORT ; prints the matching RAW path or nothing
find_raw() {
	local dir base ext cand d IFS=,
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

# usage: read_keys FILE ; sets K_DATE K_GPS K_CAM ("-" means missing)
read_keys() {
	local out d la lo mk mo
	out="$(exiftool -T -f -m -n -DateTimeOriginal -GPSLatitude -GPSLongitude \
		-Make -Model "$1" 2>/dev/null || true)"
	if [[ -z "$out" ]]; then out=$'-\t-\t-\t-\t-'; fi
	IFS=$'\t' read -r d la lo mk mo <<<"$out"
	K_DATE="${d:--}"
	K_GPS="-"
	if [[ "${la:--}" != "-" && "${lo:--}" != "-" ]]; then
		K_GPS="$(awk -v a="$la" -v o="$lo" 'BEGIN{printf "%.4f,%.4f", a, o}')"
	fi
	K_CAM="-"
	if [[ "${mk:--}" != "-" || "${mo:--}" != "-" ]]; then K_CAM="${mk:--} ${mo:--}"; fi
}

# usage: unit_tags UNIT ; prints the exiftool tag args for that unit
unit_tags() {
	case "$1" in
	date) echo "-DateTimeOriginal -CreateDate -OffsetTimeOriginal -SubSecTimeOriginal -FileCreateDate<DateTimeOriginal -FileModifyDate<DateTimeOriginal" ;;
	gps) echo "-gps:all" ;;
	cam) echo "-Make -Model -LensModel" ;;
	esac
}

# usage: key UNIT INDEX ; prints the stored value for a file in the group
key() {
	case "$1" in
	date) echo "${G_DATE[$2]}" ;;
	gps) echo "${G_GPS[$2]}" ;;
	cam) echo "${G_CAM[$2]}" ;;
	esac
}

filled=0 conflicts=0 forced=0
no_raw=() no_gps=() raw_lacks=() conflict_lines=()
PLAN_T=() PLAN_S=() PLAN_U=()

# usage: compare_unit UNIT STEM ; compares one unit across the group in F
compare_unit() {
	local unit="$1" stem="$2" i v first="" src=-1 conflict=false
	local vals=()
	for ((i = 0; i < ${#F[@]}; i++)); do
		v="$(key "$unit" "$i")"
		vals+=("$v")
		if [[ "$v" != "-" ]]; then
			if ((src < 0)); then
				first="$v"
				src=$i
			elif [[ "$v" != "$first" ]]; then
				conflict=true
			fi
		fi
	done
	if ((src < 0)); then
		if [[ "$unit" == "gps" ]]; then no_gps+=("$stem"); fi
		return 0
	fi
	if $conflict; then
		for ((i = 0; i < ${#F[@]}; i++)); do
			conflict_lines+=("  $unit ${vals[$i]}  ${F[$i]}")
		done
		conflict_lines+=("CONFLICT $unit $stem")
		if ! $FORCE; then
			conflicts=$((conflicts + 1))
			return 0
		fi
		forced=$((forced + 1))
	fi
	for ((i = 0; i < ${#F[@]}; i++)); do
		if [[ "${vals[$i]}" == "$first" ]]; then continue; fi
		if ((i == 0)); then
			raw_lacks+=("$unit ${F[0]}")
		else
			PLAN_T+=("${F[$i]}")
			PLAN_S+=("${F[$src]}")
			PLAN_U+=("$unit")
		fi
	done
}

# build the find expression for the exports
find_args=()
IFS=, read -r -a exts <<<"$TO_EXTS"
for e in "${exts[@]}"; do
	[[ ${#find_args[@]} -gt 0 ]] && find_args+=(-o)
	find_args+=(-iname "*.$e")
done

if [[ $# -eq 0 ]]; then set -- "$PWD"; fi

# group the exports by their RAW (parallel arrays, bash 3.2 has no maps)
pair_raw=() pair_exp=() raws=()
while IFS= read -r -d '' export_file; do
	raw="$(find_raw "$export_file")"
	if [[ -z "$raw" ]]; then
		no_raw+=("$export_file")
		continue
	fi
	pair_raw+=("$raw")
	pair_exp+=("$export_file")
	case "|${raws[*]+"${raws[*]}"}|" in
	*"|$raw|"*) ;;
	*) raws+=("$raw") ;;
	esac
done < <(find "$@" -type f \( "${find_args[@]}" \) -print0)
# raws joined by | above only matches when single; keep a robust dedupe
raws=()
for raw in ${pair_raw[@]+"${pair_raw[@]}"}; do
	seen=false
	for r in ${raws[@]+"${raws[@]}"}; do
		if [[ "$r" == "$raw" ]]; then seen=true; fi
	done
	if ! $seen; then raws+=("$raw"); fi
done

for raw in ${raws[@]+"${raws[@]}"}; do
	F=("$raw")
	for ((p = 0; p < ${#pair_raw[@]}; p++)); do
		if [[ "${pair_raw[$p]}" == "$raw" ]]; then F+=("${pair_exp[$p]}"); fi
	done
	G_DATE=() G_GPS=() G_CAM=()
	for f in "${F[@]}"; do
		read_keys "$f"
		G_DATE+=("$K_DATE")
		G_GPS+=("$K_GPS")
		G_CAM+=("$K_CAM")
	done
	stem="${raw%.*}"
	for unit in date gps cam; do compare_unit "$unit" "$stem"; done
done

# execute the plan: one exiftool call per distinct (target, source) pair
done_idx="|"
written="|"
for ((j = 0; j < ${#PLAN_T[@]}; j++)); do
	case "$done_idx" in *"|$j|"*) continue ;; esac
	tags=() units=""
	for ((k = j; k < ${#PLAN_T[@]}; k++)); do
		if [[ "${PLAN_T[$k]}" == "${PLAN_T[$j]}" && "${PLAN_S[$k]}" == "${PLAN_S[$j]}" ]]; then
			done_idx+="$k|"
			read -r -a t <<<"$(unit_tags "${PLAN_U[$k]}")"
			tags+=("${t[@]}")
			units+=" ${PLAN_U[$k]}"
		fi
	done
	target="${PLAN_T[$j]}" source="${PLAN_S[$j]}"
	if $DRY_RUN; then
		echo "would fill$units: $target <- $source"
		continue
	fi
	ow=()
	if $OVERWRITE || [[ "$written" == *"|$target|"* ]]; then ow=(-overwrite_original); fi
	log_verbose "fill$units: $target <- $source"
	exiftool -q -m "${ow[@]+"${ow[@]}"}" -tagsfromfile "$source" "${tags[@]}" "$target"
	written+="$target|"
	filled=$((filled + 1))
	echo "filled$units: $target <- $source"
done

echo "groups: ${#raws[@]}"
echo "filled: $filled"
echo "CONFLICT: $((conflicts + forced)) ($forced forced)"
echo "RAW-LACKS: ${#raw_lacks[@]}"
echo "NO-GPS: ${#no_gps[@]}"
echo "NO-RAW: ${#no_raw[@]}"
for l in ${conflict_lines[@]+"${conflict_lines[@]}"}; do echo "$l"; done
for l in ${raw_lacks[@]+"${raw_lacks[@]}"}; do echo "RAW-LACKS $l"; done
for l in ${no_gps[@]+"${no_gps[@]}"}; do echo "NO-GPS $l"; done
for l in ${no_raw[@]+"${no_raw[@]}"}; do echo "NO-RAW $l"; done

if [[ $conflicts -gt 0 || ${#no_gps[@]} -gt 0 ]]; then exit 2; fi
