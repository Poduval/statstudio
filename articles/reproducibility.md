# Reproducibility and methods

A point-and-click tool is only useful for serious work if you can show
what was done. STATS Studio is built around that.

**Contents:** [Methods text](#methods-text-for-every-analysis) · [An R
script that matches the app](#an-r-script-that-matches-the-app) · [What
runs where](#what-runs-where) · [Data fingerprint and
versions](#data-fingerprint-and-versions) · [Limits](#limits)

## Methods text for every analysis

Every result includes a **Methods text** block, written from what the
analysis actually ran: the test or model, the options, the sample size
and the significance level. For example, a two-sample test reports
whether Welch’s or Student’s variant was used, the alternative
hypothesis, the number of complete observations and the confidence
level. Copy it straight into a manuscript or report.

The HTML report collects all of them in a “Statistical methods” section,
together with a sentence naming the software and the R reference.

## An R script that matches the app

**⋮ \> View R code** (the three-dot menu of a project on the home page)
shows ordinary base-R code. Each analysis calls the same function the
app does (`t.test`, `aov`, `TukeyHSD`, `lm`, `kmeans`, …) with the
options you chose. Your data preparation steps are written into it too,
so the script rebuilds the prepared data first. You can:

- re-run the analysis without the app, on any machine with R;
- read exactly what was done, which is a gentle way to learn R;
- extend the analysis with your own code.

In this first version (1.0.0) the script is written in **base R only**.
It uses no tidyverse packages, so there are no pipe operators (`%>%` or
`|>`) in it.

The package’s own tests compare the script output with the app output
for every analysis, so the two cannot drift apart silently.

## What runs where

- The app runs **locally**. It needs no internet connection after the
  package is installed, and uploaded data is never sent anywhere.
- All statistics come from **base R** (`stats`, `graphics`,
  `grDevices`). The only R packages the app itself relies on are
  `shiny`, `S7`, `jsonlite` and `commonmark`.
- The interface is plain HTML, CSS and JavaScript bundled in the
  package.

## Data fingerprint and versions

The report appendix records a fingerprint of the data, the R version and
the package versions, so a reader can check that a report matches a data
set.

## Limits

STATS Studio is made for basic, routine analyses: describing data,
comparing groups, relating variables and finding clusters. It does not
cover mixed models, survival analysis, multiple imputation or other
advanced workflows. For those, start from the exported script, or use R
directly.
