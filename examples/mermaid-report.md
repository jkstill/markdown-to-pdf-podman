# Service Delivery Report

This example verifies that ordinary Markdown content and Mermaid diagrams are
rendered together in the generated PDF.

## Request Flow

The following diagram shows a simplified document conversion workflow.

```mermaid
flowchart LR
    A[Markdown source] --> B[Mermaid renderer]
    B --> C[Pandoc]
    C --> D[XeLaTeX]
    D --> E[PDF report]
```

## Processing Summary

| Stage | Input | Output | Status |
|:------|:------|:-------|:------:|
| Mermaid | Diagram source | Vector graphic | Ready |
| Pandoc | Markdown | LaTeX | Ready |
| XeLaTeX | LaTeX | PDF | Ready |

### Result

The final document should contain this text, the table above, and the rendered
workflow diagram without displaying the Mermaid source code.
