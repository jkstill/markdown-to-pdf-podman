#!/usr/bin/env bash

set -ao pipefail

# where are we?
scriptHome="$(dirname "$(readlink -f "$0")")"

# even though this is not specifically Oracle, this directory is in the oracle subdirectory.

echo "scriptHome: $scriptHome"

for f in pagebreak.lua wrap-summary-table.lua grffile.tex; do
	[[ -f "$scriptHome/bin/$f" ]] || { echo "Required file not found: $scriptHome/bin/$f" ; exit 1; }
done

PAGE_ORIENTATION=${PAGE_ORIENTATION:-landscape}
echo "PAGE_ORIENTATION: $PAGE_ORIENTATION"
[[ $PAGE_ORIENTATION == "landscape" || $PAGE_ORIENTATION == "portrait" ]] || { echo "Invalid PAGE_ORIENTATION: $PAGE_ORIENTATION. Must be 'landscape' or 'portrait'." ; exit 1; }

set -u

#source $AIHC_COMMON_DIR/aihc-functions.sh || { echo "Failed to source aiHC commons script: $AIHC_COMMON_DIR/aihc-functions.sh" ; exit 1; }

usage () {
	echo "Usage: $0 full path to markdown file"
	echo "Use PAGE_ORIENTATION=portrait or PAGE_ORIENTATION=landscape to set page orientation. Default is landscape."
	exit 1
}

markdownFile=${1:?$(usage)}

[[ -r "/$markdownFile" ]] || { echo "Markdown file is not readable: $markdownFile" ; usage; }

echo "markdownFile: $markdownFile"

REPORT_DIR=$(dirname "$markdownFile") || { echo "Failed to determine report directory from markdown file: $markdownFile" ; exit 1; }

cd $REPORT_DIR || { echo "Failed to change directory to reports directory: $REPORT_DIR" ; exit 1; }

PANDOC_TMP_DIR=$(mktemp -d -t pandoc-tmp-XXXX) || { echo "Failed to create temporary directory for pandoc processing." ; exit 1; }

echo "PANDOC_TMP_DIR: $PANDOC_TMP_DIR"

# there should be only one markdown file in the directory, but we will loop through them just in case
for mdFile in $markdownFile; do
	mdFileName=${mdFile##*/}

	echo "Processing markdown file: $mdFileName"

	texFileName="${mdFileName%.md}.tex"

	tmpMdFile=$(mktemp -u --tmpdir=$PANDOC_TMP_DIR "tmpMdFile-XXXX.md") || {
		echo "Failed to create temporary file for markdown processing."
		exit 1
	}	

	echo "texFileName: $texFileName"
	echo "tmpMdFile: $tmpMdFile"

	# uncomments this should it be needed again to break up long paragraps
	# comment out the cp command if the sed command is used, as the sed command will create the tmpMdFile with the necessary paragraph breaks
	cp "$mdFileName" "$tmpMdFile" || {
		echo "Failed to copy $mdFileName to temporary file for processing."
		exit 1
	}
	#sed -r -e 's/\.([[:space:]]+)([A-Z])/\.\n\n\2/g' $mdFileName > $tmpMdFile || {
		#echo "Failed to fix paragraph breaks in $mdFileName"
		#exit 1
	#}

		# --template eisvogel --syntax-highlighting idiomatic \
		#
	pandoc \
		--lua-filter=$scriptHome/bin/pagebreak.lua \
		--lua-filter=$scriptHome/bin/wrap-summary-table.lua \
		-V papersize:letter \
		-V geometry:"${PAGE_ORIENTATION},margin=0.5in" \
		-V "fontsize=10pt" \
		-V mainfont="DejaVu Serif" \
		-H $scriptHome/bin/grffile.tex \
		-f gfm+attributes \
		-s -t latex \
		-i "$tmpMdFile" \
		-o "$texFileName" || {
			echo "Failed to convert $mdFileName to LaTeX"
			exit 1
		}

		tmpTexFile=$(mktemp -u --tmpdir=$PANDOC_TMP_DIR "tmpTexFile-XXXX.tex") || {
		echo "Failed to create temporary file for LaTeX processing."
		exit 1
	}

	awk '/\\includegraphics/ && !/\\begin{figure}/ { 
		print "\\begin{center}"; 
		print $0; 
		print "\\end{center}"; 
		next 
	} 
	{print}' < "$texFileName" > $tmpTexFile && \
		{ mv $tmpTexFile "$texFileName"; } || {
			echo "Failed to center images in LaTeX file $texFileName"
			exit 1
		}

	# xelatex will create the filename based on the .tex file name, and use a .pdf extension
	xelatex -interaction=nonstopmode -output-driver="xdvipdfmx -p letter -l" -halt-on-error "$REPORT_DIR/$texFileName" > /dev/null 2>&1 || {
		echo "err: $? - Failed to create PDF from LaTeX file $texFileName - Error: $(grep -Ei 'latex\s+error' "$REPORT_DIR/${texFileName%.tex}.log")"
		echo "log file: $REPORT_DIR/${texFileName%.tex}.log"
		exit 1
	}

#:<<"COMMENT"

	for tmpFile in $tmpMdFile $tmpTexFile; do
		[[ -f "$tmpFile" ]] && {
			rm -f "$tmpFile" || {
				echo "Failed to remove intermediate file: $tmpFile"
				exit 1
			}
		}
	done

#COMMENT

	pdfFileName="${texFileName%.tex}.pdf"

	echo "tex: $pdfFileName"

done



