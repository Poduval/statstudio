# Changelog

## statstudio 1.0.0

First stable release.

**This first version is written in base R only.** The analyses, the
plots and the exported R code use only the packages that ship with R. No
tidyverse packages are used, so the exported scripts contain no pipe
operators (`%>%` or `|>`). The app itself needs `shiny`, `S7`,
`jsonlite` and `commonmark`.

[`statstudio::app()`](https://poduval.github.io/statstudio/reference/app.md)
launches **STATS Studio**, a no-code, drag-and-drop statistical
workbench built with ‘shiny’. Everything runs locally in R.

### Projects and data

- A project is one data set with **chapters**. Each chapter has its own
  row filter and holds analyses and notes; results are recomputed when
  the filter or the data change. Chapters can be renamed, duplicated and
  reordered, and analyses can be moved between them.
- Start from an uploaded file or from the **Data library**: 41 classic
  data sets from `datasets`, `MASS` and `survival`, with descriptions
  and suggested methods. Nothing is downloaded.
- **Prepare your data** with project-wide steps: calculated columns,
  transforms, bins, merged categories, row filters and column filters.
- The **Data** page has an overview of every column (click one for its
  type, counts and a small plot), a Prepare tab and an Explore tab for
  quick charts.
- Projects are autosaved to a workspace folder
  (`tools::R_user_dir("statstudio", "data")`; change it with
  `options(statstudio.workspace = "path")`, or `FALSE` to turn autosave
  off) and can be saved to and opened from a single `.ssproj` file.
- Large data stay responsive: analyses are calculated only while the
  project page is open, off-screen ones when you scroll to them, and an
  “Update automatically” switch lets you recalculate on request instead.

### Analyses

- Descriptive statistics and a **Visualisation** card (scatter, line,
  bar, pie and box plots).
- Hypothesis tests (t, Wilcoxon, Kruskal-Wallis, chi-squared, Fisher’s
  exact, McNemar, …), ANOVA with post-hoc comparisons, correlation,
  regression and k-means clustering.
- Multiple testing: adjustment methods (Holm, Bonferroni,
  Benjamini-Hochberg and others) for post-hoc comparisons and for
  several variables at once, plus a chapter-wide table of raw and
  adjusted p-values.
- Every analysis gives plots, a plain-language conclusion, a **methods
  text** written from what was actually run, an “About this method”
  note, and CSV and PNG downloads. You choose which parts go into the
  project and the report.
- A searchable **Add analysis** window and a three-pane wizard
  (variables, options, live result).

### Reports and reproducibility

- One self-contained **HTML report** with chapters, tables, figures,
  conclusions, notes and a methods and reproducibility appendix, with an
  in-app preview in which your own text can be edited.
- **Markdown, R Markdown and Quarto** exports as a zip with a `figures/`
  folder.
- **View R code** shows a structured base R script that reproduces the
  whole project (data, preparation, filters and every analysis).
- **Project folder** download with the source data (`.csv`), `1_data.R`
  (prepares the data), `data.RData`, `2_analysis.R` (loads it and runs
  the analyses), `3_report.html`/`3_report.qmd` and an `.Rproj` file.
- Notes are Markdown; raw HTML in a note is shown as text, and values
  that could carry code or HTML are escaped in every export.

## statstudio 0.2.1

- Home page with a project list and an Export menu; busy indicator for
  slow work; back, forward and reload work in the browser.
- One page per analysis with Preview and Save to project; a searchable
  Add analysis window; explanatory (i) tips.
- Plot options moved into a collapsible panel; cards redraw
  independently.

## statstudio 0.2.0

- New navigation (Home, Data library, and Data, Analyses and Report per
  project) and a Data library page for every data set.
- Report preview with editable text, Markdown notes, introduction and
  closing remarks.
- Project file format version 3; older files still open.
- Fixed code and HTML injection through column names and data set names
  in the Markdown, R Markdown and Quarto exports.

## statstudio 0.1.0

- First working version: projects, Data library, data preparation,
  descriptive statistics, tests, ANOVA, correlation, regression,
  clustering, multiple testing, HTML and Markdown exports and R code
  export.
