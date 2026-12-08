---
name: clean-repository
description: Review every file in the statstudio repository and clean it up - remove caches, build artefacts, leftovers, broken or unused files, dead R code, empty files and stray assets; make all R code lintr-clean; make sure every function is documented. Use when asked to clean up, tidy, declutter or audit the repository, before a release, or after big refactors and module renames.
disable-model-invocation: true
---

# Clean the repository

Walk through **every** tracked and untracked file, find what should not be there, fix or remove it, and report. Run from the repo root, non-interactively, with `Rscript --vanilla` (the renv library may be empty).

## Hard rules

- **Inventory first, delete second.** Phases 1-4 only *report*. Show the user the list of planned deletions (grouped: safe / needs decision) and get approval before removing anything that is **tracked by git** or that is not obviously regenerable. Regenerable, git-ignored junk (`.DS_Store`, `.Rhistory`, `*.Rcheck`) may be removed straight away.
- Never touch `renv/`, `renv.lock`, `.git/`, or the user's saved projects/workspace folders.
- Never delete on the strength of a grep alone. In this app code is reached by **string**: `analysis_registry()`, `do.call`, `match.fun`, `get()`, Shiny `output$<id>`, `session$sendCustomMessage("<name>")`, `Shiny.addCustomMessageHandler`, CSS classes built with `paste0`. Confirm each "unused" candidate with the checks in Phase 4 before removing it.
- Do not edit `man/*.Rd` or `NAMESPACE` by hand; regenerate with `devtools::document()`.
- Do not commit. Leave the changes in the working tree (suggest `/commit-by-topic` at the end). Report faithfully: say what failed and what you skipped.
- Keep a baseline: record `git status --short | wc -l` and the test result **before** changing anything, so regressions are attributable.

## Phase 0 - Baseline

```sh
git status --short
Rscript --vanilla -e 'devtools::test()'      # note the PASS / FAIL / WARN / SKIP counts
```

If tests already fail, report it and continue; do not mix pre-existing failures with cleanup regressions.

## Phase 1 - Caches, artefacts and stray files

List first (`git ls-files --others --ignored --exclude-standard`, `git ls-files --others --exclude-standard`, `find . -path ./renv -prune -o -path ./.git -prune -o ...`), then remove what matches:

| Find | Where |
|---|---|
| `.DS_Store`, `Thumbs.db`, `*~`, `*.swp`, `*.bak`, `*.orig`, `*.rej`, `*.tmp` | everywhere (not inside `renv/`, `.git/`) |
| `.Rhistory`, `.RData`, `.Ruserdata`, `.Rproj.user/` | root, `tests/`, `inst/` |
| `*.Rcheck/`, `statstudio_*.tar.gz`, `release/` | root and parent of the repo |
| `src/*.o`, `src/*.so`, `*.dll` | none expected - flag if present |
| `Rplots.pdf`, `*.log`, `*.aux`, `*.out`, `*_files/`, `*_cache/` | root, `tests/`, `vignettes/` |
| `docs/` (pkgdown output, git-ignored), `.quarto/`, `node_modules/`, `__pycache__/`, `*.pyc` | root, `dev/` |
| `.ssproj`, workspace folders, `*.csv/*.rds/*.RData` test dumps | `tests/`, `inst/`, `dev/`, root: only keep if a test references them |
| Large binaries (`find . -size +1M -not -path './renv/*' -not -path './.git/*'`) | confirm each is used (screenshots, fonts, icons) |
| Files written by tests outside `tempdir()` | run tests, then `git status` - any new file is a leak |

Also check the git side: tracked files that match `.gitignore` (`git ls-files -ci --exclude-standard`) must be untracked with `git rm --cached` (ask first). Staged deletions (`D `) from earlier refactors are intentional; do not unstage them.

## Phase 2 - Broken, unused and leftover files

Check each directory against what the app really loads.

**`R/`**
- Prefix check: every file is `analysis-`, `calc-`, `core-`, `mod-`, `plot-`, `project-`, `script-`, `studio-`, `ui-`, `app.R` or `statstudio-package.R`. Modules are pairs `mod-<name>-ui.R` + `mod-<name>-server.R` (a `-results` or sub-module server may stand alone; confirm it is called).
- **Empty or near-empty files**: `find R tests inst dev -type f -size 0`, and files with only comments/whitespace (`Rscript` parse and count top-level expressions).
- Files left over from renamed modules (compare with `dev/CODEBASE.md` and `git log --diff-filter=D --name-only`): e.g. a `mod-*-ui.R` whose `*_ui()` function is never called.
- Duplicate files (`md5` of every file, `*_old.R`, `*_copy.R`, `*-backup*`, `*2.R`, `*-new.R`).
- Parse every file: `for (f in list.files("R", full.names = TRUE)) parse(f)` - a failure is a broken file.

**`inst/stat-studio/www/`**
- Every `css/*.css` and `js/*.js` is referenced from `R/studio-ui.R` (or wherever the page head is built). Unreferenced = leftover.
- Every image/font/icon in `www/` is referenced from R, CSS or JS.
- JS custom message handlers (`Shiny.addCustomMessageHandler("x")`) all have an R `sendCustomMessage("x")` and vice versa; Shiny inputs set by `Shiny.setInputValue("x")` are read in R.
- CSS: classes that exist in no R/JS/HTML string (use `grep -o '\.[a-zA-Z_-]\+' file.css | sort -u`, then grep each in `R/` and `www/js`). Report as candidates only; classes are often built with `paste0`.
- `node --check` each JS file when `node` is installed.

**`tests/testthat/`**
- Test files for functions/analyses that no longer exist; `helper-*.R` / `setup-*.R` never needed; snapshot files in `_snaps/` without a matching test; fixtures in `tests/testthat/fixtures` not referenced.
- Skipped tests that are skipped forever (`skip("TODO")`), commented-out tests.

**`dev/`, `.github/`, `.claude/`, `pkgdown/`, `vignettes/`, `man/`**
- `dev/` scripts that reference missing files or old function names; `dev/screenshots/` outputs not used by README/articles.
- Images in `man/figures/` and `vignettes/articles/images/` not referenced from `README.md`, `*.Rmd`, `_pkgdown.yml` or an Rd file.
- Workflows in `.github/workflows/` that call removed scripts or dead actions versions; `.github/*.md` still accurate.
- `.claude/skills/*` and `.claude/rules/*` mentioning files, prefixes or functions that no longer exist (grep the names).
- `man/*.Rd` with no matching documented object (regenerate with `devtools::document()` and look at `git status man`; stale Rd files are deleted by roxygen only if it owns them).

**Root**
- Only expected top-level items: `R/ inst/ man/ tests/ vignettes/ dev/ pkgdown/ docs/ renv/ .github/ .claude/`, `DESCRIPTION NAMESPACE NEWS.md README.md CLAUDE.md cran-comments.md _pkgdown.yml renv.lock .Rbuildignore .gitignore .Rprofile *.Rproj`. Anything else is a candidate.
- Every non-package top-level item is in `.Rbuildignore` (compare with `devtools::check()`'s "non-standard files/directories" NOTE); every `.Rbuildignore` / `.gitignore` pattern still matches something (drop dead patterns).

## Phase 3 - Lint all R code

lintr config belongs in the repo so every contributor and CI get the same result. If `.lintr` is missing, **propose** (and after approval create) one that matches `.claude/rules/r-style.md`, and add `^\.lintr$` to `.Rbuildignore`:

```
linters: linters_with_defaults(
    line_length_linter(100),
    object_name_linter(styles = "snake_case"),
    indentation_linter(2L),
    commented_code_linter = NULL
  )
encoding: "UTF-8"
exclusions: list("renv", "docs")
```

Read `.claude/rules/r-style.md` first and align the linters with it (line length, naming, pipe, quotes); never impose a style the rules do not state. Then:

```sh
Rscript --vanilla -e 'res <- lintr::lint_package(); print(res); cat("\n", length(res), "lints\n"); print(sort(table(vapply(res, function(l) l$linter, "")), decreasing = TRUE))'
Rscript --vanilla -e 'print(lintr::lint_dir("tests")); print(lintr::lint_dir("dev"))'
```

- Fix lints by hand or with `styler::style_file()` **only on files you also review** (styler can reflow whole files; check `git diff --stat` afterwards and revert files where it changes more than style). Commit-sized: fix one linter family at a time (whitespace, quotes, line length, naming, `T`/`F`, `1:length()`, `seq_len`).
- Never silence a lint with `# nolint` without a reason in the comment. `# nolint: object_name_linter. S7 class constructor` is fine; a bare `# nolint` is not.
- Also run `lintr::unused_import_linter()`-style checks: `Rscript --vanilla -e 'lintr::lint_package(linters = list(lintr::unused_import_linter(), lintr::object_usage_linter()))'`. `object_usage_linter` finds unused local variables and undefined globals; shiny's `import(shiny)` and S7 can cause false positives - list them, don't blindly fix.
- Target: **0 lints** in `R/` and `tests/`. If something cannot be fixed, list it with the reason.
- JS/CSS are not covered by lintr. If `node`/`npx` exist, optionally `node --check` the JS and report; do not add a JS toolchain.

## Phase 4 - Dead code and unnecessary code

Build the list of candidates, then verify each one.

1. **Unused functions.** Define the set of top-level functions per file (`parse()` + `getParseData()` or `ls(asNamespace("statstudio"), all.names = TRUE)` after `devtools::load_all()`). For each name, count the references in `R/`, `tests/`, `inst/`, `dev/` using word-boundary grep (`grep -rnw "name" R tests inst dev`). Zero references outside its own definition = candidate. Exclude:
   - the export `app()`,
   - S7 `method<-` / `new_generic` / `new_class` registrations and `.onLoad` hooks,
   - registry entries and anything referenced by a string (`"calc_..."`, `paste0("calc_", id)`), `do.call`, `match.fun`, `get`, `getFromNamespace`, `switch` dispatch tables,
   - Shiny module `*_ui` / `*_server` pairs called from the router with `paste0`.
   Optional cross-check if installed: `goodpractice::gp(checks = c("no_import_package_as_a_whole", "no_export_pattern"))` (the full `gp()` also lists unused/duplicated code) and `covr::package_coverage()` - a function with 0 % coverage **and** 0 references is almost certainly dead; 0 % coverage alone is not.
2. **Unused arguments and variables**: `lintr::object_usage_linter`, plus function arguments never used in the body.
3. **Commented-out code blocks**, `browser()`, `debug()`, `print()`/`cat()` debugging, `message("DEBUG")`, `# TODO`/`FIXME`/`XXX` (report each; remove only dead code, keep real TODOs the user owns), unreachable branches (`if (FALSE)`), duplicate function bodies (two functions with identical bodies).
4. **Duplicate or stale constants**: unused entries in lookup tables, unused i18n/label strings, registry entries without a file, `analysis-info` texts for analyses that do not exist.
5. **Unused imports/dependencies**: every `Imports` package used (`pkg::` or `@importFrom`); every `Suggests` package used in tests/examples; no `library()` / `require()` calls inside `R/`; no `source()` calls; no `setwd()` / `options()` / `par()` changes without restoring (`on.exit`).
6. **Dependencies on the wrong side**: `pkg::` usage in `R/` of a package listed only in Suggests (needs `requireNamespace()` guard).

After each batch of removals: `devtools::load_all()` and `devtools::test()`. A removal that breaks anything gets reverted.

## Phase 5 - Documentation

- **Every function in `R/` has a roxygen block** (`#'`) with at least a title line. Exported: full `@param`, `@return`, `@examples` (wrapped in `if (interactive())` for `app()`), `@export`. Internal: at least title + `@noRd` (or `@keywords internal` when it should appear in the manual); a short `@param`/`@return` is expected for non-trivial helpers.
- Find undocumented functions: parse each file, list top-level `name <- function` with no `#'` line directly above (`getParseData` comments), then add the missing blocks. Do **not** invent behaviour: read the function body and its callers first.
- Documentation matches code: `@param` names equal the real arguments (`devtools::check()` warns on mismatch: "Documented arguments not in \usage", "Undocumented arguments"), no copy-pasted titles, `@return` states the class/shape.
- S7 classes and methods: each `new_class()` documents its properties; generics have a title.
- File-level: `R/statstudio-package.R` carries the package doc and `@import`/`@importFrom` lines; `DESCRIPTION` Description is current.
- Run `Rscript --vanilla -e 'devtools::document()'` and inspect `git status --short man NAMESPACE`: removed functions must remove their Rd files; there must be no hand-edited Rd.
- Spelling and links (optional, report only): `spelling::spell_check_package()`, `urlchecker::url_check()`.
- Markdown docs (`README.md`, `NEWS.md`, `CLAUDE.md`, `dev/CODEBASE.md`, articles): referenced file paths, function names, and modules exist (`grep` each backticked name); update `dev/CODEBASE.md` whenever files, prefixes, modules or message names changed.

## Phase 6 - Package-level checks suited to this project

- `devtools::check(args = "--no-manual")`: 0 errors, 0 warnings; list notes. A "non-standard file" NOTE means a missing `.Rbuildignore` line.
- Tests write only under `tempdir()` (set the workspace option) - confirm with `git status` after running them.
- Package size: `R CMD build` tarball size and `du -sh inst/stat-studio/www` - flag bundled assets > 1 MB.
- Secrets and personal data: grep for `password`, `token`, `api[_-]?key`, `secret`, absolute paths like `/Users/`, e-mail addresses other than the `cre` in `DESCRIPTION`. Remove hard-coded absolute paths from code, docs and scripts.
- Line endings and encoding: no CRLF in tracked text files, all files UTF-8 (`file --mime-encoding`), non-ASCII characters in `R/` only as `\u` escapes (check says "non-ASCII characters").
- Executable bits: only scripts like `dev/startapp.sh` are executable (`git ls-files -s | grep ^100755`).
- Trailing whitespace and missing final newline in text files (`git diff --check` after changes, plus `grep -rn ' $' R`).
- NEWS/version/README install line in sync (`/check-package` covers this in full; run it as the last step).

## Phase 7 - Re-verify and report

1. `Rscript --vanilla -e 'devtools::document()'`
2. `Rscript --vanilla -e 'devtools::test()'` - compare with the Phase 0 baseline.
3. `Rscript --vanilla -e 'lintr::lint_package()'` - must be 0.
4. `Rscript --vanilla -e 'devtools::check(args = "--no-manual")'`
5. The app still builds: the `testthat` app-build test in step 2 covers it; for a manual check run `/run`.

Final report, short:

| Phase | Result | Evidence |
|---|---|---|
| 1 Caches / stray files | removed N, list | paths |
| 2 Broken / unused / leftovers | removed N, kept M (why) | paths |
| 3 Lint | before -> after lint count | per-linter table |
| 4 Dead code | removed functions, kept (why) | names + file:line |
| 5 Docs | blocks added, mismatches fixed | names |
| 6 Package checks | check result | counts |
| 7 Tests | baseline vs now | PASS/FAIL |

Then: what was left for the user's decision, what was skipped and why, and the suggestion to run `/commit-by-topic`. Do not commit or push.

## Tools and references

- [lintr](https://lintr.r-lib.org/) - linters, `.lintr` configuration, `unused_import_linter`, `object_usage_linter`.
- [goodpractice](https://github.com/ropensci-review-tools/goodpractice) - `gp()` bundles R CMD check, lintr, covr and cyclocomp and flags dead or duplicated code (optional; not in Suggests).
- [covr](https://covr.r-lib.org/) - find never-executed code.
- [styler](https://styler.r-lib.org/) - automatic formatting.
- [spelling](https://docs.ropensci.org/spelling/) and [urlchecker](https://urlchecker.r-lib.org/) - doc spelling and dead links.
- [R Packages (2e)](https://r-pkgs.org/) - conventions for structure, documentation and `.Rbuildignore`.
