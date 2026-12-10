## Submission

This is a new submission (statstudio 1.0.0).

## Files written to the user's system

While the app is in use, projects are autosaved to
`tools::R_user_dir("statstudio", "data")`. Users can delete saved projects from
the app's project list. `options(statstudio.workspace = "path")` changes the
folder and `options(statstudio.workspace = FALSE)` turns autosave off. The tests
set this option to a folder under `tempdir()`.

## Test environments

* local macOS (aarch64), R 4.5.0: `R CMD check --as-cran` with
  `_R_CHECK_FORCE_SUGGESTS_=true`
* GitHub Actions: macOS (release), Windows (release), Ubuntu (devel, release and
  oldrel-1)
* win-builder, R-devel (2026-12-09 r91045): 0 errors, 0 warnings, 1 note
  ("New submission")

## R CMD check results

0 errors | 0 warnings | 3 notes (local macOS)

* "New submission" (CRAN incoming feasibility).
* "checking for future file timestamps ... unable to verify current time": the
  check could not reach its time server; not a package issue.
* "Skipping checking HTML validation: 'tidy' doesn't look like recent enough
  HTML Tidy": a local tool limitation, not a package issue.
