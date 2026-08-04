#!/usr/bin/env bash

set -auo pipefail

# walk the directories in the AIHC_REPORTS_DIR
# convert markdown reports to PDF using pandoc and LaTeX

# where are we?
scriptHome="$(dirname "$(readlink -f "$0")")"

# even though this is not specifically Oracle, this directory is in the oracle subdirectory.

echo "scriptHome: $scriptHome"

CMD="${scriptHome}/pandoc-latex-to-pdf.sh"

[[ -x "$CMD" ]] || {
  echo "Error: driver script not found or not executable: $CMD"
  exit 1
}

usage () {
  echo "Usage: $0 full path to Markdown file"
  echo "Uses podman to run a container with podman and LaTeX to create a PDF from a Markdown file."
  echo

  echo
  echo "Environment Variables:"
  echo "  DEBUG         Set to 'true' to enable debug mode (default: false)"
}

set -ao pipefail

DEBUG=${DEBUG:-false}
#echo "Debug mode is $DEBUG"

markdownFile="$1"
[[ -r "/$markdownFile" ]] || { usage; exit 1; }
BASEDIR=$(dirname "$markdownFile")

IMAGE="localhost/pandoc-latex-oracle8:3.6"

if [[ "$DEBUG" == "true" ]]; then
  echo "Running in debug mode. The command will be printed but not executed."
  echo "Command: $CMD $markdownFile"
fi

echo 
echo "Running command in container: $CMD $markdownFile"
echo 

set -u

#set -vx
if [[ "$DEBUG" == "true" ]]; then
	podman run --rm -it \
		-v $BASEDIR:/root/${BASEDIR#/home/$(id -un)/}:z \
		-v $scriptHome:/root/${scriptHome#/home/$(id -un)/}:z \
		-w "/root/${BASEDIR#/home/$(id -un)/}" \
		$IMAGE 
else
	podman run --rm -it \
		-v $BASEDIR:/root/${BASEDIR#/home/$(id -un)/}:z \
		-v $scriptHome:/root/${scriptHome#/home/$(id -un)/}:z \
		-w "/root/${BASEDIR#/home/$(id -un)/}" \
		$IMAGE \
		"/root/${CMD#/home/$(id -un)/}" "/root/${markdownFile#/home/$(id -un)/}"
fi

