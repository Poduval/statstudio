---
paths:
  - "R/**/*.R"
  - "inst/stat-studio/www/**"
  - "tests/testthat/**"
---
# Keep `dev/CODEBASE.md` current

`dev/CODEBASE.md` is the map other work starts from (`CLAUDE.md` says to read it first). When a change does any of the following, update it in the same change:

- adds, renames, moves or deletes a file in `R/`, or introduces a new filename prefix;
- adds or removes a module, an analysis, a prep step type, an export, or a view id;
- adds, renames or removes a custom message or input name between R and JS (the R <-> JS table);
- changes the `Analysis` contract, `studio_state()` fields, or what a test file covers (the test table).

Before finishing such a change, read the "if I touch X, also check Y" table and the layer diagrams for the affected area, fix wrong or missing entries, and list the CODEBASE.md edit in the summary. If nothing in the list applies, leave the file alone. `/sync-docs` does the full alignment before a release.
