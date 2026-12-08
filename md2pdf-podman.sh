#!/usr/bin/env bash

set -euo pipefail

script_home="$(dirname -- "$(readlink -f -- "$0")")"
driver="$script_home/pandoc-latex-to-pdf.sh"

usage() {
	cat <<EOF
Usage: $(basename "$0") -f MARKDOWN_FILE [options]

Run the Markdown-to-PDF converter in its Podman container. Relative and
absolute Markdown file paths are accepted. The PDF is written beside the
Markdown file.

Options:
  -f FILE         Markdown file to convert (required)
  -o ORIENTATION  Page orientation: landscape or portrait (default: landscape)
  -n              Do not draw rules between table rows
  -d              Open an interactive shell in the container instead of converting
  -i IMAGE        Container image (default: localhost/pandoc-latex-oracle8:3.6)
  -h              Show this help message
EOF
}

die() {
	echo "Error: $*" >&2
	echo >&2
	usage >&2
	exit 1
}

markdown_file=""
orientation="landscape"
debug=false
row_rules=true
image="localhost/pandoc-latex-oracle8:3.6"

while getopts ":df:hi:no:" option; do
	case "$option" in
		d) debug=true ;;
		f) markdown_file=$OPTARG ;;
		h) usage; exit 0 ;;
		i) image=$OPTARG ;;
		n) row_rules=false ;;
		o) orientation=$OPTARG ;;
		:) die "Option -$OPTARG requires an argument." ;;
		\?) die "Unknown option: -$OPTARG" ;;
	esac
done
shift $((OPTIND - 1))

(( $# == 0 )) || die "Unexpected positional arguments are not supported."
[[ -n "$markdown_file" ]] || die "A Markdown file is required."
[[ -r "$markdown_file" ]] || die "Markdown file is not readable: $markdown_file"
[[ "$orientation" == "landscape" || "$orientation" == "portrait" ]] || \
	die "Orientation must be 'landscape' or 'portrait'."
[[ -x "$driver" ]] || die "Driver script not found or not executable: $driver"

markdown_file="$(readlink -f -- "$markdown_file")"
report_dir="$(dirname -- "$markdown_file")"
markdown_name="$(basename -- "$markdown_file")"
container_file="/work/report/$markdown_name"

podman_command=(
	podman run --rm
	-v "$report_dir:/work/report:z"
	-v "$script_home:/opt/pandoc-latex:ro,z"
	-w /work/report
)

if [[ "$debug" == true ]]; then
	podman_command+=(-it "$image")
else
	podman_command+=(
		"$image"
		/opt/pandoc-latex/pandoc-latex-to-pdf.sh
		-f "$container_file"
		-o "$orientation"
	)
	[[ "$row_rules" == true ]] || podman_command+=(-n)
fi

printf 'Command:'
printf ' %q' "${podman_command[@]}"
printf '\n'
"${podman_command[@]}"
