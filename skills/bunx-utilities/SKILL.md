---
name: bunx-utilities
description: Use on-demand zero-install Bun CLI utilities via `bunx` for codebase context packing (repomix), Mermaid diagram rendering (mmdc), offline HTML git diff generation (diff2html), dead code detection in JS/TS (knip), and exporting Markdown slides to PDF (slidev). Trigger when the user asks to pack code for review/AI, check token usage, render Mermaid diagrams to SVG/PNG, generate a visual diff report, audit unused JS/TS files or exports, or export Slidev slides.
---

# Bunx Utilities

Execute lightweight developer utilities via `bunx` without modifying project `package.json` or installing global dependencies.

## Global Rules
- **Non-interactive only**: Never launch interactive TUIs or blocking dev servers (e.g., no `slidev` dev server, no interactive `npkill`). Every command must exit cleanly on its own.
- **Keep stdout clean**: Always write heavy outputs (packed XML/MD, HTML diffs, SVG/PNG/PDF) to files (prefer `/tmp/` or user-specified paths) rather than dumping them to stdout.
- **Verify Bun first**: Assume `bunx` is available; if a command fails due to network/registry restrictions, report the exact error instead of retrying blindly.

## 1. Codebase Packing & Token Audit (`repomix`)
Use when the user wants to inspect token distribution or bundle a directory/module into a single AI-friendly file.

- **Check token distribution tree** (fast way to spot context hogs):
  ```bash
  bunx repomix --token-count-tree --no-file-summary <target_dir>
  ```
- **Pack with Tree-sitter compression** (keeps signatures/interfaces, cuts ~70% tokens):
  ```bash
  bunx repomix <target_dir> --compress --style xml -o /tmp/repomix-output.xml
  ```
- Optional filters: `--include "src/**/*.java"` or `--ignore "**/*.test.*"`.

## 2. Render Mermaid Diagrams (`@mermaid-js/mermaid-cli`)
Use when turning `.mmd` files or generated Mermaid architecture/sequence/ER diagrams into images.

- Save Mermaid source to a `.mmd` file first, then render:
  ```bash
  bunx -p @mermaid-js/mermaid-cli mmdc -i <input.mmd> -o <output.svg> -b transparent
  ```
- Use `.png` with `-s 2` if the user needs high-DPI raster output for docs/Wiki.

## 3. Offline Visual Git Diff (`diff2html-cli`)
Use when the user wants a clean, shareable, side-by-side HTML diff report for offline code review.

- Generate from current unstaged/staged changes or a commit range:
  ```bash
  git diff <base_ref> | bunx diff2html-cli -i stdin -s side -F /tmp/diff-report.html --su hidden
  ```
- Report the generated file path so the user can open it in a browser.

## 4. Unused Code & Dependency Audit (`knip`)
Use **only** in JavaScript / TypeScript repositories to clean up dead files, unused exports, or unused dependencies (especially after large refactors).

- Run read-only audit with compact output:
  ```bash
  bunx knip --no-progress
  ```
- Summarize findings grouped by unused files, unused dependencies, and unused exports before deleting anything.

## 5. Export Markdown Slides (`@slidev/cli`)
Use when exporting an existing Slidev Markdown deck to PDF/PNG.

- **Export to PDF** (non-blocking):
  ```bash
  bunx @slidev/cli export <slides.md> --output <slides.pdf>
  ```
- Do not start the live preview server unless the user explicitly asks to preview interactively.
