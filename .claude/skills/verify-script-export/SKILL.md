---
name: verify-script-export
description: Check that the exported R script reproduces what the app shows - run the generated script for every analysis and prep step on example data and compare its numbers with the engine and prepared data. Use after changing any calc-, script- or project-prep file, before a release, or when asked whether the R code export is faithful.
---

# Verify the R script export

In a no-code tool the script export is the audit trail, so drift between `calc-X` and `script-X` is a correctness bug. `tests/testthat/test-project-script.R` already runs generated scripts; this skill goes wider and reports. Run from the repo root with `Rscript --vanilla`.

1. **Coverage check (static)**: every analysis in `analysis_registry()` has `script =` set; every method/option branch in `calc-X.R` (each `switch`/`if` on an option) has a matching branch in `script-X.R`. List gaps with `file:line`.
2. **Coverage of the tests**: for each analysis, which option combinations does `test-project-script.R` run? List analyses/branches not run by any test.
3. **Run it**: write a scratch script (scratchpad dir, never the repo) that, for each analysis and each method option on a suitable built-in data set (iris, mtcars, ToothGrowth, PlantGrowth, ...):
   - builds a `Project` with one item, resolves it through the engine (`analysis@run(data, roles, opts)`),
   - assembles the script with the project-script assembler, runs it in a clean `new.env()` with `Rscript --vanilla` (only base packages attached; the script must not call package internals or need `statstudio`),
   - compares the main numbers (statistics, p-values, coefficients, counts) with `all.equal(tolerance = 1e-6)`.
   Do the same for every prep step type: script output vs. `project_prepared()$data`.
4. **Escaping**: use column names and text with quotes, backticks, `$`, `\`, newlines and unicode; the script must parse (`parse(text = )`) and give the same results.
5. **Report**: a table of analysis x option -> OK / differs / script error, with the first differing quantity and both values. Distinguish a real drift from a harness problem (random seeds: the script must set the same seed as `with_seed`).

Fix only what the user asks. For a drift, fix `script-X.R` (the engine is the reference unless the engine is wrong; then say so and use `/stats-validation`), and add the failing case to `test-project-script.R`. Do not loosen tolerances to pass. Never commit scratch files.
