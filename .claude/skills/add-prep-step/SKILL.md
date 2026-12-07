---
name: add-prep-step
description: Add a new project-wide data-preparation step type (new column, transform, bin, merge, filter, ...) to STATS Studio end to end - PrepStep constructor, validation, apply, description, script lines, form, save/load, tests. Use when the user asks for a new data preparation or Prepare-tab operation. For analyses use add-analysis.
---

# Add a data-preparation step

A step is a `PrepStep(type, output, params)` in `R/project-prep.R`. Steps run before chapter filters, in order, and are mirrored in four places that must agree. Read `R/project-prep.R` (`prep_transform`, `prep_bin`, `prep_merge` are the templates) and `tests/testthat/test-project-prep.R` first.

Settle first (ask only if unclear): the step type id, what it reads and creates (new column vs. changed rows/columns), its parameters, and the plain-base-R equivalent. Base R only; no new dependencies.

1. **Constructor and values** in `R/project-prep.R`: `prep_<type>(...)` builds the `PrepStep`; a pure `prep_<type>_values(x, ...)` does the computation on a vector or data frame (no Shiny).
2. **The four mirrors** (they must give the same data and be extended together):
   - `step_problems(step, df)`: user-readable problems (missing column, wrong type, bad parameter). A step with problems is skipped and reported, never fatal.
   - `apply_step(df, step)`: the transformation.
   - `describe_step(step)`: one plain sentence (shown in the step list and the report appendix).
   - `script_step_lines(step, df)`: plain base-R lines for the script export. Every literal goes through `script_str()`, `script_chr()`, `script_num()`, `script_lgl()`, `script_col()`, `script_bq()`; user text must never become code.
3. **Default name**: extend `prep_default_name()` if the step creates a column.
4. **Form**: add the type to the step chooser and its inputs in `R/mod-data-prep-ui.R`, and the handler that builds the step and calls `prep_check_add()` / `project_add_step()` in `R/mod-data-prep-server.R`. Show `step_problems()` messages in the form.
5. **Save/load**: `steps_to_list()` and `R/project-io.R` store `type`, `output`, `params`; make sure the new params round-trip through JSON (numbers, character vectors, empty vectors) and that an old file without the type still loads.
6. **Cache key**: steps are part of `item_key()` (`project-resolve.R`); verify that changing a parameter invalidates cached results.
7. **Tests** in `tests/testthat/test-project-prep.R`: step vs. the direct R call, refused/skipped cases, save/load round trip, the exported script rebuilds the same prepared data (run it and compare with `project_prepared()`), and the module case.
8. **Docs**: `NEWS.md` bullet, the Prepare section of `vignettes/articles/`, README if user-visible, and the touch-table row in `dev/CODEBASE.md` if names changed. Then run `/check-package`; if the form changed, `/qa-app`.
