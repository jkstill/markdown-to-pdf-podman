# Pandoc LaTeX PDF Converter

Convert GitHub-flavored Markdown documents to PDF with Pandoc and XeLaTeX,
including diagrams defined in fenced Mermaid code blocks. The repository
includes a Podman image definition, a host-side container wrapper, and a
standalone conversion script.

## Requirements

The recommended workflow requires Podman. Building the image downloads Pandoc
3.6.4 and installs XeLaTeX, the recommended LaTeX packages, and DejaVu fonts.

Running the converter without Podman requires these commands on the host:

- `pandoc`
- `xelatex`
- `xdvipdfmx`

Documents containing Mermaid diagrams also require `mmdc` from
`@mermaid-js/mermaid-cli` and Google Chrome installed at
`/usr/bin/google-chrome-stable`.

## Build the image

```bash
./podman-refresh.sh
```

Use `-n` for a clean, no-cache build or `-y` to skip the confirmation prompt:

```bash
./podman-refresh.sh -n -y
```

Run `./podman-refresh.sh -h` for all image, Dockerfile, and dry-run options.

## Convert with Podman

Pass either a relative or absolute Markdown path with `-f`:

```bash
./md2pdf-podman.sh -f docs/report.md
./md2pdf-podman.sh -f /home/user/reports/report.md -o portrait
```

The generated PDF is written next to the Markdown source. The source directory
is mounted at `/work/report` in the container, so images and other resources
referenced relative to the Markdown file remain available during conversion.

Fenced Mermaid blocks are detected automatically and rendered as fitted PDF
graphics before Pandoc processes the document:

````markdown
```mermaid
flowchart LR
    A[Markdown] --> B[PDF]
```
````

See [`examples/mermaid-report.md`](examples/mermaid-report.md) for a complete
document containing headings, a table, and a Mermaid diagram.

Table rows are separated by horizontal rules so wrapped cells stay readable.
Use `-n` to leave the rules out:

```bash
./md2pdf-podman.sh -f docs/report.md -n
```

Use `-d` to open an interactive shell in the configured container for
troubleshooting:

```bash
./md2pdf-podman.sh -f docs/report.md -d
```

## Convert without Podman

When Pandoc and the required LaTeX packages are installed locally, call the
driver directly:

```bash
./pandoc-latex-to-pdf.sh -f docs/report.md
./pandoc-latex-to-pdf.sh -f docs/report.md -o portrait
```

The driver preserves the generated `.tex` file and LaTeX build files beside
the resulting PDF. Temporary Markdown processing files are removed
automatically.

## Command reference

```text
podman-refresh.sh       Build or refresh the converter image
md2pdf-podman.sh        Run the converter through Podman
pandoc-latex-to-pdf.sh  Run Pandoc and XeLaTeX directly
```

Each script supports `-h` for its complete option list.

## License

This project is licensed under the [MIT License](LICENSE).
