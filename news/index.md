# Changelog

## statstudio (development version)

- **Calmer Data and Analyses pages.** On the Data page, click a column
  to see its type, counts and a small distribution plot in a side panel
  (where you also switch numeric/categorical); the preview is folded
  away. On the Analyses page each analysis shows its title and one
  result line, can be folded with the arrow, and has Edit plus a
  three-dot menu (move, remove); the row filter and the chapter note
  take less room.

- **Three-pane analysis wizard.** Variables on the left, the variable
  slots and options in the middle, the live result on the right; each
  pane scrolls on its own and the explanatory paragraphs moved into
  the (i) tips.

- **Update automatically, or on request.** The Analyses page has an
  “Update automatically” switch (on by default; off by default for data
  with more than 200,000 rows). Off, nothing is recalculated by itself:
  analyses whose settings or data changed stay on screen marked
  “Outdated”, and “Update results” (or “Refresh” on one card)
  recalculates them. The Explore tab then draws its chart when you press
  “Draw chart”. The choice is saved with the project; older project
  files open as before.

- **Open the project folder in RStudio.** The downloaded project folder
  now contains an `.Rproj` file; double-click it to open the folder as
  an RStudio project.

- **Cleaner home page.** “How it works” is now a process diagram (New
  project, Add data, Prepare, Analyse, Export). Your projects sit on the
  left, each with an Open button and a three-dot menu (exports, view R
  code, duplicate, delete). “What you can do” is a scrolling gallery
  with two cards per row and filter chips for the goals (Describe,
  Compare groups, …) and the project features.

- **Faster project page.** Analyses are only calculated while the
  project page is open. A chapter calculates its first three analyses at
  once; the others show a placeholder and are calculated when you scroll
  to them (or press “Compute now”). Editing a note, a title or a plot
  option no longer recalculates the other analyses. After a change to
  the data (a type, a preparation step) only the analyses you can see
  are calculated again.

- The autosave no longer rewrites a project that is already saved (for
  example right after opening it), and the Explore tab draws a random
  sample (50,000 rows, with a note) for scatter plots of very large
  data; counts, histograms and box plots still use every row.

- **Choose what an analysis shows.** Under the preview, “Include in the
  project and report” lists the parts of the result: conclusion,
  warnings, methods text, every table and every plot. Untick what you do
  not need; it is left out of the project page, the HTML report and the
  Markdown/Rmd/qmd export (and kept when you edit the analysis later or
  save and reopen the project). The numbers themselves are unchanged,
  and p-values of a hidden table still count in the chapter’s
  multiple-testing adjustment. Project files gain an optional `hide`
  list per item; older files open as before. Every analysis card on the
  project page has the same choice in its “Show in report” menu, so you
  can change it without reopening the wizard.

- **Clearer “View R code”.** The R script now has banner headings for
  the data, data preparation, every chapter and every analysis. The code
  dialog reads them: an outline on the left, collapsible parts (Section,
  Chapter, Analysis) with a copy button each, and syntax highlighting.
  “Copy all” and the downloaded script are unchanged apart from the
  banners.

- **Lighter autosave.** The compressed data part of a project file is
  kept and reused, so an edit that does not change the data only
  rewrites the small rest (steps, chapters, items). For 50,000 rows x 9
  columns a save drops from about 0.34 s to 0.02 s. Files are unchanged
  for readers.

- **Faster on Windows.** Cache keys and data fingerprints are now hashed
  in memory (R \>= 4.5) instead of through a temporary file per hash,
  which was slow where antivirus scans every new file. The Data library
  reads MASS and survival data without loading the packages, so the
  catalogue builds about four times faster. Fingerprints no longer
  depend on the platform’s line endings, so projects saved on Windows
  and macOS agree.

## statstudio 0.2.1

- **A calmer Home page.** The five big total tiles are one line (“3
  projects · 212 rows of data · 4 analyses · 3 chapters”). “How it
  works” and “What you can do” are open for new users and fold away once
  there are projects. A project’s row has **Open** and **Export**; the
  folder download moved into the Export menu as **Project folder**, so
  Save and Export are no longer two buttons for similar things.

- **A busy indicator for slow work.** When R takes longer than 0.4 s (a
  large analysis, many plots), a thin bar and a label (“Running the
  analysis…”) appear, so the app no longer looks frozen.

- **Editing no longer redraws the whole Analyses page.** Each result
  card and its plots are drawn on their own: changing a note, a plot
  option or a filter redraws only what it affects, and every card keeps
  the tab you selected (for example the histogram).

- **Back, Forward and reload work.** The address shows the page
  (`#/project`, `#/report`, …), so the browser’s Back and Forward
  buttons move between the pages you visited, pages can be bookmarked,
  and the tab title names the page. Reloading a project page reopens the
  project you were working on.

- **One page per analysis, no Next button.** Variables, Options and the
  results preview are on a single page. **Preview** shows the results
  without changing the project; **Save to project** adds them to a
  chapter chosen next to it (another chapter or a new one), and **Update
  item** saves an edited item. Cancel discards the draft. Internal:
  `stepper_ui()` and the `studio:step` message are gone.

- **Explanations where you need them.** A small (i) button now opens a
  short note next to: Chapters, the chapter row filter, multiple
  testing, the numeric/categorical type, the variable roles of the
  wizard, Prepare your data, Saving and exporting, and the report
  export. Internal: `help_tip()`.

- **Three wizard steps instead of four.** Plot options moved from their
  own step into a collapsible **Plot options** panel above the results,
  so an analysis runs after Variables and Options. Analyses without plot
  inputs show no panel.

- The Analyses page no longer repeats the project name or the “Go to
  data” and “Preview report” buttons; the header has them.

- **Add analysis is now a searchable window.** The **Add analysis**
  button (top right of every project page, in the chapter header, in an
  empty chapter and as **Change analysis** in the wizard) opens a list
  of all analyses. Search by name or method (“t-test”) or filter by goal
  (Describe, Compare groups, Find relationships, Discover groups,
  Visualise). The separate Hub page is gone.

- Internal: `Analysis` has `categories` and `keywords` (see
  `analysis_categories()`); new analyses should set both.

- New option `statstudio.max_upload_mb` sets the upload size limit
  (default 50).

- Internal: the project page server is split into
  `mod-project-server.R`, `mod-project-filter-server.R` and
  `mod-project-items-server.R`; every internal function now has a short
  roxygen description; no `<<-` in the data preparation script builder.

- Added a deployment article, a coverage workflow and contributing
  notes.

## statstudio 0.2.0

- **Clearer navigation**: the top bar has **Home** and **Data library**;
  the open project has its own row of tabs: **Data**, **Analyses** and
  **Report**.
- **Data library**: also lists the data used in your saved projects, and
  every data set has a detail page with its columns, summaries and first
  rows.
- A project’s **Data** page has the tabs **Overview**, **Prepare** (with
  a preview of the result) and **Explore** (quick charts of one or two
  variables).
- The home page shows totals over all projects and lists them in a table
  you can search and sort.
- **Report preview**: see the report in the app before exporting it
  (Project \> Preview report). Your own text can be edited there:
  project title, introduction, closing remarks, chapter titles, headings
  and notes. Everything R computes (conclusions, tables, figures,
  methods text) is locked.
- Notes are Markdown, can be given a heading, and can be inserted
  anywhere in a chapter. The report can have an introduction and closing
  remarks. Raw HTML in a note is shown as text.
- The project file format is now version 3. Older files still open;
  version 3 files need this version of the package or later.
- New dependency: ‘commonmark’ (already required by ‘shiny’).
- Fixed: column names, data set names and other values could carry R
  code or raw HTML into the Markdown, R Markdown and Quarto exports.
- Fixed: a backslash in the project name broke the R Markdown and Quarto
  header.
- Fixed: a linked image in a note gave a link nested inside a link.

## statstudio 0.1.0

First release.

[`statstudio::app()`](https://poduval.github.io/statstudio/reference/app.md)
launches **STATS Studio**, a no-code, drag-and-drop statistical
workbench built with ‘shiny’. Everything runs locally in R.

### Help and notes

- The options step of every analysis has an “About this method” box for
  the method selected: what it does, what to check, how to read the
  result, and the help of the R functions used, read from the installed
  packages.
- You can write notes on any analysis result, on the results step or on
  the project page. They are printed with that analysis in the HTML
  report and the Markdown, R Markdown and Quarto exports, and as
  comments in the R script.

### Projects

- The landing page lists your projects and explains how the app works.
  Every project starts with **New project**: name it, then upload data
  or pick a sample from the **Data library**.
- The **Data library** lists 41 small and medium-sized classic data sets
  (up to 1,000 rows) from the `datasets`, `MASS` and `survival`
  packages, with a description, size, share of missing values and the
  methods each is good for. Nothing is downloaded; data sets whose
  package is not installed are left out.
- A project is one data set with **chapters**. Each chapter has its own
  row filter (“males only”) and holds analyses and notes. Analyses are
  stored as specs and recomputed, so changing a filter updates the
  results. Chapters can be duplicated, renamed, and reordered by drag
  and drop; items can be moved between chapters and edited again in
  their wizard.
- **Prepare your data** adds project-wide steps that run before chapter
  filters: calculated columns, transforms (log, square root, z-score,
  rank, …), bins, merged categories, row filters and column filters.
- Projects are autosaved to a workspace folder
  (`tools::R_user_dir("statstudio", "data")`; change it with
  `options(statstudio.workspace = "path")`, or `FALSE` to turn autosave
  off) and can be saved to and opened from a single `.ssproj` file.

### Analyses

- Descriptive statistics and a **Visualisation** card (scatter, line,
  bar, pie and box plots).
- Hypothesis tests (t, Wilcoxon, Kruskal-Wallis, chi-squared, Fisher’s
  exact, McNemar, …), ANOVA with post-hoc comparisons (Tukey HSD,
  pairwise t or Wilcoxon), correlation, regression, and k-means
  clustering.
- Multiple testing: adjustment methods (Holm, Bonferroni,
  Benjamini-Hochberg and others) for post-hoc comparisons and for
  several variables at once, plus a chapter-wide table of raw and
  adjusted p-values with a warning about expected false positives.
- Every analysis gives plots, a plain-language conclusion and a
  **methods text** written from what was actually run, with CSV and PNG
  downloads.

### Export and reproducibility

- **Report:** one self-contained HTML file with chapters, tables,
  figures, conclusions, notes and a methods and reproducibility
  appendix.
- **Quarto (.qmd), R Markdown (.Rmd) and Markdown (.md)** as a zip with
  a `figures/` folder.
- **View R code** shows a base-R script that reproduces the whole
  project (data, preparation steps, filters and every analysis); its
  results are checked against the app’s.
- **Save** downloads a project folder with the R code, prepared data and
  report.

### Website

- The pkgdown site <https://poduval.github.io/statstudio/> has a
  getting-started guide, one article per analysis, and articles on
  projects, exports and reproducibility.
