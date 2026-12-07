# Contributing to statstudio

1.  Read `dev/CODEBASE.md` (layers, the `Analysis` contract, “if I touch
    X, also check Y”).
2.  Add an analysis with the `calc-` / `plot-` / `script-` / `analysis-`
    files and one line in `analysis_registry()`; add a screen as
    `mod-<name>-ui.R` + `mod-<name>-server.R`.
3.  Every function gets a short roxygen block (`@param`, `@return`,
    `@noRd` for internal ones). Only
    [`app()`](https://poduval.github.io/statstudio/reference/app.md) is
    exported.
4.  Keep engines free of Shiny, no `<<-`, no
    [`library()`](https://rdrr.io/r/base/library.html) in `R/`.
5.  Run `devtools::document()`, `devtools::test()` and
    `devtools::check()` before opening a pull request. Update `NEWS.md`
    and `dev/CODEBASE.md` when behaviour or files change.
