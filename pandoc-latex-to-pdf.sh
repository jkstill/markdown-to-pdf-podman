#!/usr/bin/env bash

set -euo pipefail

script_home="$(dirname -- "$(readlink -f -- "$0")")"

usage() {
	cat <<EOF
Usage: $(basename "$0") -f MARKDOWN_FILE [options]

Convert a Markdown file to PDF with Pandoc and XeLaTeX. Relative and absolute
Markdown file paths are accepted. The PDF and intermediate LaTeX files are
written beside the Markdown file.

Options:
  -f FILE         Markdown file to convert (required)
  -o ORIENTATION  Page orientation: landscape or portrait (default: landscape)
  -n              Do not draw rules between table rows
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
row_rules=1

while getopts ":f:hno:" option; do
	case "$option" in
		f) markdown_file=$OPTARG ;;
		h) usage; exit 0 ;;
		n) row_rules=0 ;;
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

for required_file in pagebreak.lua wrap-summary-table.lua grffile.tex puppeteer-config.json; do
	[[ -f "$script_home/bin/$required_file" ]] || \
		die "Required file not found: $script_home/bin/$required_file"
done

markdown_file="$(readlink -f -- "$markdown_file")"
report_dir="$(dirname -- "$markdown_file")"
markdown_name="$(basename -- "$markdown_file")"
tex_file_name="${markdown_name%.md}.tex"
pdf_file_name="${tex_file_name%.tex}.pdf"

temporary_dir="$(mktemp -d -t pandoc-tmp-XXXXXX)"
rendered_markdown=""
cleanup() {
	[[ -n "$rendered_markdown" ]] && rm -f "$rendered_markdown"
	rm -rf "$temporary_dir"
}
trap cleanup EXIT

temporary_markdown="$temporary_dir/input.md"
temporary_tex="$temporary_dir/centered.tex"

echo "Processing: $markdown_file"
cp "$markdown_file" "$temporary_markdown"
cd "$report_dir"

pandoc_input="$temporary_markdown"
if grep -Eq '^[[:space:]]*(```|:::)mermaid[[:space:]]*$' "$temporary_markdown"; then
	command -v mmdc > /dev/null 2>&1 || \
		die "Mermaid content was found, but mmdc is not installed."

	echo "Rendering Mermaid diagrams"
	rendered_markdown="$(mktemp --tmpdir="$report_dir" .mermaid-rendered-XXXXXX.md)"
	mmdc \
		--puppeteerConfigFile "$script_home/bin/puppeteer-config.json" \
		--input "$temporary_markdown" \
		--output "$rendered_markdown" \
		--artefacts "$temporary_dir" \
		--outputFormat pdf \
		--pdfFit || die "Failed to render Mermaid diagrams."
	pandoc_input="$rendered_markdown"
fi

pandoc \
	--lua-filter="$script_home/bin/remove-strikeout.lua" \
	--lua-filter="$script_home/bin/pagebreak.lua" \
	--lua-filter="$script_home/bin/wrap-summary-table.lua" \
	-V papersize:letter \
	-V geometry:"$orientation,margin=0.5in" \
	-V fontsize=10pt \
	-V mainfont="DejaVu Serif" \
	-H "$script_home/bin/grffile.tex" \
	-f gfm+attributes \
	-s -t latex \
	--resource-path="$report_dir:$temporary_dir" \
	"$pandoc_input" \
	-o "$tex_file_name" || die "Failed to convert $markdown_name to LaTeX."

awk -v row_rules="$row_rules" '/\\includegraphics/ && !/\\begin{figure}/ {
	print "\\begin{center}";
	print $0;
	print "\\end{center}";
	next
}
# Separate table body rows with a rule so wrapped cells do not run together.
row_rules && /\\endlastfoot/ { in_body = 1; row_ended = 0; print; next }
/\\end{longtable}/ { in_body = 0 }
in_body && row_ended { print "\\midrule\\noalign{}" }
in_body { row_ended = /\\\\[[:space:]]*$/ }
{ print }' "$tex_file_name" > "$temporary_tex"
mv "$temporary_tex" "$tex_file_name"

xelatex_driver="xdvipdfmx -p letter"
[[ "$orientation" == "landscape" ]] && xelatex_driver+=" -l"

if ! xelatex -interaction=nonstopmode \
	-output-driver="$xelatex_driver" \
	-halt-on-error "$tex_file_name" > /dev/null 2>&1; then
	log_file="$report_dir/${tex_file_name%.tex}.log"
	echo "Error: Failed to create PDF from $tex_file_name." >&2
	if [[ -r "$log_file" ]]; then
		grep -Ei 'latex[[:space:]]+error|^!' "$log_file" | tail -n 5 >&2 || true
		echo "Log file: $log_file" >&2
	fi
	exit 1
fi

echo "PDF created: $report_dir/$pdf_file_name"
