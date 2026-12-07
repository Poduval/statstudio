---
name: add-export-format
description: Add or change a project export (HTML report, Markdown/Rmd/qmd, R script, project folder zip, .ssproj) in STATS Studio so every export stays consistent. Use when the user asks for a new export format, a new section in the exports, or a new download button.
---

# Add or change an export

The exports share one source of truth, the `Project`, and each renders it in its own file. They must agree on content (intro, chapters, items, user notes, methods, preparation steps, closing). Read `R/project-report.R` (`report_blocks()`), `R/project-markdown.R` (`build_markdown()`), `R/project-script.R`, `R/project-folder.R` and `tests/testthat/test-project-report.R`, `test-project-notes.R`, `test-project-folder.R` first.

| Export | File | Entry point |
|---|---|---|
| HTML report (and preview) | `project-report.R` | `report_blocks()`, `build_report()`, `write_report()` |
| Markdown / Rmd / qmd zip | `project-markdown.R` | `build_markdown()` (figures in `figures/`) |
| R script | `project-script.R` + `script-*.R` | assembler and escaping helpers |
| Project folder zip | `project-folder.R` | `write_project_folder_zip()` |
| Save file | `project-io.R` | `.ssproj` JSON |

For a **new format**:
1. New `R/project-<format>.R` (pure R, no Shiny), banner `# ==== Project: <format> export ====`. Take the project and an optional result `cache`; resolve items with the same resolver the others use (`project-resolve.R`) so results are identical.
2. Render the same blocks as the report: intro, prep steps appendix, chapters with item title, user text (through `project-notes.R`, which makes Markdown safe; never paste raw user text into HTML or code), methods text, tables, plots, family/adjustment card, closing.
3. Escape for the target format (see `md_esc()`, `md_neutralise()`, the `script_*()` helpers for code).
4. Download button: add the UI and a `downloadHandler` in `R/mod-landing-server.R` (per project id) and/or `R/mod-report-server.R` (open project). Filenames come from the project name, sanitised.
5. If the format belongs in the folder zip, add it to `write_project_folder()`.

For a **new section or field** in existing exports: change all of them together, then `project-io.R` if it is stored.

Tests: build the export from a small project with a user note containing `<script>`, `|`, backticks and `$` characters and check nothing leaks unescaped; check the new section appears in every export; extend the notes test (`test-project-notes.R`). Docs: `NEWS.md`, README export table, the articles, and `dev/CODEBASE.md`. Then `/check-package` and `/qa-app` (downloads).
