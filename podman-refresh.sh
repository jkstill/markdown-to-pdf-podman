#!/usr/bin/env bash

set -ao pipefail

DRYRUN=${DRYRUN:-false}

imageName="pandoc-latex-oracle8:3.6"
dockerFile=Dockerfile.pandoc-latex
echo "Image: $imageName"

# ask the user if --no-cache should be used
read -p "Do you want to use --no-cache? (y/n) "  useNoCache
useNoCache=${useNoCache:-n}

CMD="podman build --pull -f $dockerFile -t $imageName  $( [[ $useNoCache == "y" ]] && echo "--no-cache" ) ."

echo
echo "CMD: $CMD"

# press ENTER to continue, q to quit
echo
read -p "Press ENTER to continue, or 'q' to quit: " userInput
echo

# just quit on anything other than ENTER
if [[ -n "$userInput" ]]; then
	echo "Exiting."
	exit 0
fi

echo
echo "Building image with: $CMD"
echo

# using an array to run the command is documented to work better than using just a standar variable.
[[ $DRYRUN == "true" ]] && echo "Dry run: $CMD" && exit 0
declare -a runCmd
runCmd+=("$CMD")
${runCmd[0]}

podman image prune -f

