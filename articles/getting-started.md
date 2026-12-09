# Getting started

**STATS Studio** is the Shiny app shipped by the statstudio package. You
install the package once, start the app from R, and then do everything
by pointing and dragging in your browser. There is no code to write, no
server and no account: the app runs on your own computer and your data
never leaves it.

**Contents:** [Install](#install) · [Launch](#launch) · [1. Manage your
projects](#manage-your-projects) · [2. Load data](#load-data) · [3.
Check how the data was read](#check-how-the-data-was-read) · [4. Pick an
analysis](#pick-an-analysis) · [Who is it for?](#who-is-it-for)

## Install

``` r

# from GitHub
remotes::install_github("Poduval/statstudio")

# or from a release tarball
install.packages("statstudio_0.2.1.tar.gz", repos = NULL, type = "source")
```

The package needs R 4.1 or newer. Its only dependencies are `shiny`,
`S7`, `jsonlite` and `commonmark`; every analysis uses base R.

## Launch

``` r

statstudio::app()
```

The app opens in your browser (or the RStudio / Positron viewer). Stop
it by pressing Esc or Ctrl+C in the R console, or by closing the R
session.

## 1. Manage your projects

The app opens on the **Home** page. Keep a separate project for each
study or data set: all of them are listed on the left, with their data,
analyses and when they were last saved. Projects are saved automatically
on your computer. At the top, a diagram shows how the app works (New
project, Add data, Prepare, Analyse, Export); on the right, a gallery
shows what you can do, with filters for the goals (Describe, Compare
groups, …).

![The home page: how it works, your projects on the left and what you
can do on the right.](images/landing-light.png)

The home page: how it works, your projects on the left and what you can
do on the right.

- **Switch between projects**: press **Open** on a row, or **Continue**
  on the project you are working on.
- **Find one**: search by project or data name; the most recently saved
  come first.
- **See the whole picture**: the totals under the list show the number
  of projects, the size of their data, the saved analyses by type,
  preparation steps and chapters.
- **Take it with you**: the three-dot menu of a project row exports it
  (folder, report, Quarto, R Markdown, code, data, `.ssproj`) or
  duplicates it; or open a `.ssproj` file from another computer.
- **Tidy up**: **Delete project** in the same menu removes a project you
  no longer need.

## 2. Load data

Start from the home page with **New project**: name it, then drop in
your own file, or try one of four built-in samples (`iris`, `mtcars`,
`ToothGrowth`, `PlantGrowth`) to explore the app first. **Data library**
in the top bar (also behind **Browse data** on the home page) lists the
data of your saved projects and 41 classic data sets that ship with R
(`datasets`, `MASS`, `survival`) with a description, size, missing
values and the methods each suits. Search, filter by field, choose
**View details** to see a data set’s columns and first rows, and press
**Start project**.

![New project: name it, then add a file or pick a
sample.](images/new-project.png)

New project: name it, then add a file or pick a sample.

![The Data library lists example data sets and what each is good
for.](images/data-library.png)

The Data library lists example data sets and what each is good for.

- **Files**: CSV, TSV, TXT, TAB and DAT, up to 50 MB. The delimiter is
  detected automatically (comma, semicolon, tab or pipe) and semicolon
  files are read with a decimal comma. Under **Import settings** you can
  override the delimiter and decimal mark, and say whether the first row
  holds column names.
- **Saved projects**: a `.ssproj` file reopens a whole project, data
  included. See [Projects, reports and
  scripts](https://poduval.github.io/statstudio/articles/projects-and-export.md).

Everything has a dark theme as well. Use the moon button in the top bar;
the app remembers your choice.

## 3. Check how the data was read

A project has its own tabs below the top bar: **Data**, **Analyses** and
**Report**. Right after loading, **Data \> Overview** shows what the app
understood: row and column counts, how many columns are numeric or
categorical, the number of missing cells and a table of the columns.
Click a column to see its details and a small plot on the right; the
first rows are folded under **Preview the first rows**.

![The data overview for iris.](images/overview-full.png)

The data overview for iris.

Each column gets a detected **type**, which decides where you can use it
later: numeric columns can be measured and modelled, categorical columns
define groups. If a guess is wrong, for example a numeric code such as
`cyl` that really is a group label, click that column and choose **Treat
as categorical** (or **Treat as numeric**) in its details. The change
applies everywhere in the project.

**Data \> Prepare** adds calculated columns, transforms, bins, merged
categories and filters, and shows the result underneath. The steps run
before every analysis, are saved with the project and appear in the R
code.

![Prepare: a calculated column, with the result
underneath.](images/data-prepare.png)

Prepare: a calculated column, with the result underneath.

**Data \> Explore** draws a quick chart of one or two variables: a
histogram or bar chart for one, and a scatter plot, box plot or grouped
bar chart for two. Explore saves nothing; use the Visualisation analysis
for a chart you want to keep.

![Explore: a quick scatter plot of two numeric
variables.](images/data-explore.png)

Explore: a quick scatter plot of two numeric variables.

## 4. Pick an analysis

Choose **Add analysis** (top right of every project page). A window
lists every analysis; search by name or method (for example “t-test”) or
filter by goal (Describe, Compare groups, Find relationships, Discover
groups, Visualise), then click an analysis to open its wizard.

Every analysis is one page with three panes (the variable list, the
slots and options, and the result) and **Preview** and **Save to
project** buttons, described in [Analyses in
detail](https://poduval.github.io/statstudio/articles/analyses.md).

## Who is it for?

- **People who do not code** get a guided route from a file to tables,
  plots and a plain-language conclusion.
- **People who know R** get a quick first look at new data. Every option
  mirrors the base R function it calls (`t.test`, `aov`, `lm`, `kmeans`,
  …), and **Export \> View R code** shows the whole session as a script
  you can copy and extend.

STATS Studio is meant for basic, routine analyses. It is not a
replacement for a full modelling workflow.
