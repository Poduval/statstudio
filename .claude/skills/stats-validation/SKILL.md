---
name: stats-validation
description: Validate the statistical correctness of STATS Studio engines and wording - compare calc- results with reference values and direct R calls across options and edge cases, and review methods text, info popups and interpretation sentences for accuracy. Use after changing a calc- file or analysis texts, before a release, or when asked whether the statistics are right.
---

# Statistical validation of engines and wording

The audience uses this app without coding, so a wrong number or a misleading sentence is the worst bug. `tests/testthat/test-calc.R` compares engines with direct R calls; this skill is a deeper audit. Run from the repo root with `Rscript --vanilla`; scratch scripts go in the scratchpad dir. The generic `data:statistical-analysis` and `data:validate-data` skills may help with method choices.

## A. Numbers

For each `calc-X.R`, per method and option:
1. **Reference**: reproduce the result with the plain R function (or a published example: textbook values, R help-page examples, `datasets` documentation) and compare with `all.equal(tolerance = 1e-6)`. Include effect sizes, confidence intervals, post-hoc adjustments (`core-adjust.R`), df, and any statistic the engine derives itself (Cohen's d, eta squared, R^2, VIF, ...); for derived ones check the formula against a reference.
2. **Defaults**: do the defaults match the R function's (e.g. `var.equal = FALSE`, `p.adjust` method, `alternative`, `conf.level`)? A silent difference is a finding.
3. **Edge cases**: missing values (listwise vs. pairwise, stated?), tiny groups (n < 3), a constant variable, perfect separation or collinearity, zero variance, ties, unbalanced designs (ANOVA type of sums of squares), factors with unused levels, very large p-values/rounding (`fmt_p`: `<0.001`, never `0`).
4. **Assumption checks** shown to the user (normality, homogeneity): right test, right object (residuals, not raw data, where that is the convention), and not presented as proof.
5. **Multiple testing** (`project-family.R`): adjustment applied to the right family, method named correctly.

## B. Wording

Read `core-methods.R`, `interpret_p()`, `analysis-info.R`, `analysis-method-info.R` and every `methods_*()`:
- The sentence must follow from the run (test actually used, options, n, alpha), not from a template that can contradict the result (e.g. "Welch" when `var.equal = TRUE`).
- No causal claims from correlation or non-significance as "no effect"; p-value described correctly; one- vs. two-sided stated.
- Info popups and "About this method" name the right R function and assumptions.

## Report

A table: analysis / method -> OK, differs, or unclear, with both values and `file:line`. Mark which are real engine bugs, which are intentional documented choices, and which are wording. Fix only what was asked; add every confirmed bug as a regression case to `test-calc.R` first. Do not change a reference to match the engine.
