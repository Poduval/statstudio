# Skills vendored from posit-dev/skills

Source: https://github.com/posit-dev/skills (commit 9519594, MIT, Copyright Posit PBC; see POSIT-SKILLS-LICENSE).
Unmodified copies of (r-lifecycle was dropped: it needs the `lifecycle` dependency and the package has one export): r-package-development, r-testthat, r-cran-extrachecks, r-cran-status,
r-tidyverse-style, shiny-r-optimize. To update, re-copy from upstream.
Project-specific skills (add-analysis, add-module, ...) are our own; where they overlap
with these, the project rules in `.claude/rules/` and CLAUDE.md win.

## Project overrides (these win over the vendored skills)

- Do not run `air format` or reformat existing files; match the surrounding style (`.claude/rules/r-style.md`).
- No new dependencies (`usethis`, `lifecycle`, `cli`, ...) without `DESCRIPTION` Imports/Suggests and `renv.lock` updates; do not call `usethis::` helpers, create files by hand.
- Tests: keep the existing style (engines vs direct R calls in `test-calc.R`, `testServer` in `test-studio-app.R`); no snapshot tests unless asked. Test files are not paired 1:1 with `R/` files (`calc-`, `mod-`, `plot-` prefixes).
- `NEWS.md`: follow its existing format, no issue-number or alphabetical-by-function rule.
- Internal helpers use `@noRd`; `app()` is the only export.
- `r-tidyverse-style` only on explicit request, and never against `.claude/rules/r-style.md` (banners, `stop(call. = FALSE)`, no `library()` in `R/`).
- Pointers: `/check-package` and `/release-package` -> `r-cran-extrachecks`; `/qa-app` -> `shiny-r-optimize` for slow views.
