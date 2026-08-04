#!/usr/bin/env bash

set -euo pipefail

usage() {
	cat <<EOF
Usage: $(basename "$0") [options]

Build or refresh the Podman image used to convert Markdown files to PDF.

Options:
  -d              Print the build command without running it
  -f DOCKERFILE   Dockerfile to use (default: Dockerfile.pandoc-latex)
  -i IMAGE        Image name and tag (default: pandoc-latex-oracle8:3.6)
  -n              Build without using cached layers
  -y              Build without asking for confirmation
  -h              Show this help message
EOF
}

die() {
	echo "Error: $*" >&2
	echo >&2
	usage >&2
	exit 1
}

dry_run=false
docker_file="Dockerfile.pandoc-latex"
image_name="pandoc-latex-oracle8:3.6"
no_cache=false
assume_yes=false

while getopts ":df:i:nyh" option; do
	case "$option" in
		d) dry_run=true ;;
		f) docker_file=$OPTARG ;;
		i) image_name=$OPTARG ;;
		n) no_cache=true ;;
		y) assume_yes=true ;;
		h) usage; exit 0 ;;
		:) die "Option -$OPTARG requires an argument." ;;
		\?) die "Unknown option: -$OPTARG" ;;
	esac
done
shift $((OPTIND - 1))

(( $# == 0 )) || die "Unexpected positional arguments are not supported."
[[ -r "$docker_file" ]] || die "Dockerfile is not readable: $docker_file"

build_command=(podman build --pull -f "$docker_file" -t "$image_name")
[[ "$no_cache" == true ]] && build_command+=(--no-cache)
build_command+=(.)

printf 'Image: %s\nCommand:' "$image_name"
printf ' %q' "${build_command[@]}"
printf '\n'

if [[ "$dry_run" == true ]]; then
	echo "Dry run: build and image prune were not executed."
	exit 0
fi

if [[ "$assume_yes" != true ]]; then
	read -r -p "Press ENTER to continue, or enter 'q' to quit: " user_input
	if [[ -n "$user_input" ]]; then
		echo "Exiting."
		exit 0
	fi
fi

"${build_command[@]}"
podman image prune -f
