---
name: sync-docs
description: Find every Markdown/R Markdown document in statstudio (README, NEWS, CLAUDE.md, dev/CODEBASE.md, .claude rules and skills, CONTRIBUTING, cran-comments, pkgdown articles) and make sure they match the code and each other - versions, file names, prefixes, modules, functions, skills, commands, features, links, images. Use when asked to update, align, sync or audit documentation, after refactors, renames, new analyses or modules, and before a release.
---

# Sync documentation with the code

The code is the source of truth. Every statement in a document about files, functions, modules, messages, commands, versions or features must be true **today**. Run from the repo root. Report each document as aligned / fixed / needs decision.

## Hard rules

- **Verify, don't recall.** Every path, function name, module, skill, command or number you keep in a doc must be confirmed by `ls`, `grep`, `Rscript` or by reading the file in this session.
- Fix documents to match code, never the reverse. If the code looks wrong, report it instead of changing it.
- Edit prose minimally: correct the stale fact, keep the author's wording and structure. Do not rewrite sections or add new marketing text.
- Never hand-edit `man/*.Rd` or `NAMESPACE` (`devtools::document()`). Never touch `renv/` or `docs/` (generated).
- Keep the CLAUDE.md rules intact: `dev/CODEBASE.md` must be updated when files, prefixes, modules or R/JS message names change.
- Do not invent history for `NEWS.md`: write entries only from `git log` / the diff. Do not commit; suggest `/commit-by-topic`.
- Screenshots are not regenerated here (`/update-screenshots` does that); only report outdated ones.

## Phase 1 - Inventory

```sh
git ls-files -co --exclude-standard | grep -E '\.(md|Rmd|qmd)$' | grep -v '^renv/'
```

Also include `DESCRIPTION` (Title, Description, URL), `_pkgdown.yml`, `.github/workflows/*.yaml` and `inst/**/*.md` when they restate facts. Skip generated output (`docs/`, `man/`, `renv/`). Get each file's last-modified commit (`git log -1 --format=%cs -- <file>`) and compare with the newest commit touching `R/`: a doc far older than the code it describes is the first suspect.

## Phase 2 - Collect the facts (source of truth)

Build this table once, from the code, then check every document against it.

| Fact | How to get it |
|---|---|
| Package version, R requirement, license | `DESCRIPTION` |
| Imports / Suggests | `DESCRIPTION` |
| Exported functions | `NAMESPACE` |
| `R/` files and prefixes | `ls R` |
| Modules | `ls R/mod-*` grouped into `-ui` / `-server` pairs |
| Analyses registered | `analysis_registry()` in `R/studio-registry.R`, and `ls R/calc-* R/plot-* R/script-* R/analysis-*` |
| R <-> JS message and input names | `grep -rn "sendCustomMessage\|addCustomMessageHandler\|setInputValue" R inst` |
| CSS/JS files | `ls inst/stat-studio/www/css inst/stat-studio/www/js` and how `R/studio-ui.R` loads them |
| Skills and rules | `ls .claude/skills .claude/rules`, each `description:` line |
| Commands used in docs | `dev/build.R`, `dev/startapp.sh`, `.github/workflows/*.yaml` |
| Tests | `ls tests/testthat` |
| Built-in data sets and feature list | `R/core-datasets.R`, the analysis specs, `.ssproj`/export formats in `R/project-*.R` |
| Test/check status | `devtools::test()` result (only if a doc quotes numbers) |

## Phase 3 - Check each document

### `CLAUDE.md`
- Layout table: every path and prefix exists; every `R/` file family is covered; removed files (old `mod-hub-*`) are gone; new ones (`mod-picker-*`, `mod-project-items-*`, `mod-project-filter-*`, `picker.css`) are listed.
- Dependency sentence matches `DESCRIPTION` Imports exactly.
- Commands and skill list: every skill in `.claude/skills/` appears with an accurate one-line purpose; no skill listed that does not exist.
- R version statements match `DESCRIPTION` and CI.

### `dev/CODEBASE.md`
- Diagrams and tables: layers, module/state flow, the `Analysis` contract (fields in `R/studio-contract.R`), R <-> JS names, "if I touch X, also check Y". Every file, function, module and message name appears in the code (grep each). Add new ones, remove deleted ones.

### `README.md`
- Install line and version, feature tour, screenshots (each image path exists and is referenced; image content matches current UI - report if UI changed since the image's commit), dependency claims, badges point at existing workflows, links resolve.

### `NEWS.md`
- Top heading equals `DESCRIPTION` Version; heading style consistent; one entry per user-visible change since the previous version heading (`git log <last-version-commit>..HEAD --oneline`). Missing entries are **added**; entries describing features that no longer exist are **flagged** (history is not rewritten).

### `cran-comments.md`
- Names the current version, the environments actually checked, and the real `R CMD check` result (rerun `devtools::check()` if the numbers are stale or ask the user).

### `.github/CONTRIBUTING.md`
- Setup, test and check commands run as written; mentions the real skills, prefixes, style rules and branch/commit conventions; matches `.claude/rules/*`.

### `.claude/rules/*.md` and `.claude/skills/*/SKILL.md`
- Front matter valid (`name` equals the directory name, `description` present and says when to use it).
- Rules: the path globs in front matter match existing files; guidance does not contradict `CLAUDE.md`, `DESCRIPTION` or CI (R version, style, linters, `.lintr`).
- Skills: every file, function, folder, prefix, command or other skill they mention exists (`add-analysis` names the real files and registry function; `add-module` the router and `-ui`/`-server` naming; `add-frontend-asset` the real page-head file; `check-package` the real CI matrix; `release-package` real build paths; `update-screenshots` the real script in `dev/screenshots/` and output folder). Steps that no longer work are corrected.

### `vignettes/articles/*.Rmd` and `_pkgdown.yml`
- Every article is listed in `_pkgdown.yml` and every entry exists; reference index covers the exported function(s).
- Feature names, menu labels, button names and workflow steps match the UI strings in `R/mod-*-ui.R` / `R/ui-*.R` / `R/analysis-*.R` (grep the exact label).
- Install lines and version numbers current (`grep -rn "statstudio_[0-9]\|0\.[0-9]\+\.[0-9]\+" README.md vignettes`).
- Image paths exist; images in `vignettes/articles/images/` and `man/figures/` that no document uses are reported.
- Code chunks are `eval = FALSE`/never run, so verify function names and arguments by hand against the code.

### `DESCRIPTION` and in-app texts
- `Description` mentions the real current feature set; `URL` and `BugReports` match the repository.
- `R/analysis-info.R` and `R/analysis-method-info.R` cover exactly the registered analyses.

## Phase 4 - Cross-document consistency

Check that the **same fact says the same thing everywhere**: version, R requirement, dependency list, number and names of analyses, module list, skill list, command lines, license, app name ("STATS Studio" vs "statstudio"), project term ("project", "chapter", "item"), file extension (`.ssproj`), export formats. List each conflict, decide the authoritative value from the code, and fix the others.

## Phase 5 - Links and references

- Relative links and images: resolve every `[text](path)` / `![](path)` / `<img src>` to an existing file (case-sensitive).
- Anchors: `#heading` links match an existing heading, including the table of contents in `CLAUDE.md`.
- External URLs: `Rscript --vanilla -e 'urlchecker::url_check()'` when installed; report broken ones, do not guess replacements.
- Spelling (report only): `Rscript --vanilla -e 'spelling::spell_check_files(c("README.md","NEWS.md"), lang = "en-GB")'`; check the `en-GB`/`en-US` choice against `DESCRIPTION` `Language`.
- Formatting: one H1 per file, no skipped heading levels, tables render (consistent column counts), code fences closed and tagged, no trailing whitespace, final newline.

## Phase 6 - Apply and verify

1. Fix the stale statements found above, smallest edit that makes them true.
2. Re-grep every name you wrote or kept; re-run the link check.
3. `Rscript --vanilla -e 'devtools::document()'` and `git status --short man NAMESPACE` (docs only changes must not alter these unexpectedly).
4. Optional: `Rscript --vanilla -e 'devtools::build_readme()'` is **not** used (README is plain Markdown); to preview the site: `RENV_CONFIG_AUTOLOADER_ENABLED=FALSE Rscript --vanilla -e 'pkgdown::check_pkgdown()'`.
5. `git diff --stat` - only `.md`/`.Rmd`/`_pkgdown.yml`/`DESCRIPTION` text should change.

## Report

Short table, one row per document:

| Document | Status | What was stale -> what it says now (file:line) |
|---|---|---|

Then list: conflicts resolved between documents, items that need the user's decision (e.g. screenshots outdated, NEWS entries for removed features, wording that is a product choice), anything skipped and why. Finish by suggesting `/check-package` and `/commit-by-topic`. Do not commit or push.
