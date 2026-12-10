#!/usr/bin/env python3
"""Build STATS-Studio-User-Manual.pdf: the STATS Studio user manual (the user journey).

Self-contained: the text lives in this file (edit MANUAL below, then re-run).
Screenshots come from vignettes/articles/images/ in this repository.

Needs Google Chrome (headless, used for printing) and `pypdf` (to find the
page numbers for the table of contents).
Usage: python3 build_user_manual.py [--chrome /path/to/chrome] [--out STATS-Studio-User-Manual.pdf]
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

from pypdf import PdfReader

HERE = Path(__file__).resolve().parent
IMG = "../../vignettes/articles/images/"  # relative to this folder
VERSION = "1.0.0"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

CSS = """
@page { size: A4; margin: 18mm 16mm 18mm 16mm; }
@page :first { margin: 0; }
* { box-sizing: border-box; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font: 10.5pt/1.5 -apple-system, "Helvetica Neue", Arial, sans-serif; color: #14202e; margin: 0; }
h1 { font-size: 22pt; margin: 0 0 4pt; color: #2a5c85; }
h2 { font-size: 15pt; margin: 0 0 6pt; color: #2a5c85; border-bottom: 2px solid #d5e3ef; padding-bottom: 4pt; }
h3 { break-after: avoid; font-size: 11.5pt; margin: 12pt 0 3pt; color: #14202e; }
p { margin: 0 0 6pt; }
.lead { font-size: 11.5pt; color: #4a5b6c; }
section { margin-top: 16pt; }
section.toc-page { break-before: page; break-after: page; margin-top: 0; }
h2 { break-after: avoid; }
.toc a { color: inherit; text-decoration: none; display: flex; gap: 10pt; width: 100%; }
.toc .t { flex: 1; }
.toc .pg { color: #2a5c85; font-weight: 700; min-width: 16pt; text-align: right; }
.cover { width: 210mm; height: 296mm; position: relative; overflow: hidden; background: #f2f7fb; margin: 0; }
.cover .band { background: linear-gradient(135deg, #1f4766 0%, #2a5c85 60%, #356f9f 100%); color: #fff; height: 150mm; padding: 22mm 20mm 0; position: relative; }
.cover .band::after { content: ""; position: absolute; left: 0; right: 0; bottom: 0; height: 3mm; background: #c3ee7a; }
.cover .brand { display: flex; align-items: center; gap: 12mm; }
.cover .brand img { height: 52mm; filter: drop-shadow(0 3mm 4mm rgba(0,0,0,.35)); }
.cover .kicker { text-transform: uppercase; letter-spacing: .18em; font-size: 9pt; color: #c3ee7a; font-weight: 700; margin-bottom: 4mm; }
.cover h1 { font-size: 40pt; line-height: 1.05; color: #fff; margin: 0 0 4mm; }
.cover .lead { font-size: 13pt; color: #dbe8f3; max-width: 105mm; margin: 0; }
.cover .shot { position: absolute; left: 20mm; right: 20mm; top: 112mm; border-radius: 3mm; overflow: hidden; background: #fff; border: 1px solid #cfdce8; box-shadow: 0 6mm 14mm rgba(20, 50, 80, .30); }
.cover .shot img { display: block; width: 100%; height: 100mm; object-fit: cover; object-position: top left; }
.cover .flow { position: absolute; left: 20mm; right: 20mm; top: 224mm; display: flex; gap: 4mm; }
.cover .flow div { flex: 1; text-align: center; font-size: 8.5pt; color: #4a5b6c; border-top: 2px solid #2a5c85; padding-top: 2mm; }
.cover .flow b { display: block; color: #2a5c85; font-size: 10pt; }
.cover .foot { position: absolute; left: 20mm; right: 20mm; bottom: 12mm; display: flex; justify-content: space-between; color: #4a5b6c; font-size: 8.5pt; border-top: 1px solid #cfdce8; padding-top: 3mm; }
.toc { margin: 8pt 0 0; padding: 0; list-style: none; }
.toc li { padding: 5pt 0; border-bottom: 1px solid #e3ecf4; display: flex; gap: 10pt; }
.toc b { color: #2a5c85; min-width: 14pt; }
.steps { counter-reset: s; padding: 0; list-style: none; margin: 6pt 0 8pt; }
.steps li { counter-increment: s; position: relative; padding: 0 0 5pt 26pt; }
.steps li::before { content: counter(s); position: absolute; left: 0; top: 1pt; width: 17pt; height: 17pt; border-radius: 50%; background: #2a5c85; color: #fff; font-weight: 700; font-size: 9pt; text-align: center; line-height: 17pt; }
.btn { display: inline-block; border: 1px solid #9db4c8; background: #f2f7fb; border-radius: 5pt; padding: 0 5pt; font-weight: 600; font-size: 9.5pt; white-space: nowrap; }
.note, .tip, .warn { border-left: 4px solid; border-radius: 4pt; padding: 6pt 9pt; margin: 8pt 0; break-inside: avoid; }
.note { background: #eaf2f9; border-color: #2a5c85; }
.tip { background: #e9f6ee; border-color: #2f8f5b; }
.warn { background: #fff4e0; border-color: #d98a00; }
.note::before, .tip::before, .warn::before { font-weight: 700; display: block; font-size: 9pt; text-transform: uppercase; letter-spacing: .04em; }
.note::before { content: "Good to know"; color: #2a5c85; }
.tip::before { content: "Tip"; color: #2f8f5b; }
.warn::before { content: "Watch out"; color: #b06f00; }
table { width: 100%; border-collapse: collapse; margin: 6pt 0 10pt; font-size: 9.5pt; break-inside: avoid; }
th, td { text-align: left; padding: 4pt 7pt; border-bottom: 1px solid #dbe6ef; vertical-align: top; }
th { background: #eaf2f9; color: #2a5c85; }
figure { margin: 8pt 0 10pt; break-inside: avoid; }
figure img { width: 100%; max-height: 88mm; object-fit: cover; object-position: top; border: 1px solid #cfdce8; border-radius: 6pt; display: block; }
figcaption { font-size: 8.5pt; color: #4a5b6c; margin-top: 3pt; }
code { font: 9pt Menlo, monospace; background: #eef3f8; padding: 0 3pt; border-radius: 3pt; }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12pt; }
.two figure img { max-height: 55mm; }
.check li { margin-bottom: 3pt; }
"""

def fig(name, caption):
    return f'<figure><img src="{IMG}{name}"><figcaption>{caption}</figcaption></figure>'

MANUAL = f"""
<div class="cover">
  <div class="band">
    <div class="brand">
      <img src="../../man/figures/logo.png" alt="statstudio logo">
      <div>
        <div class="kicker">User manual</div>
        <h1>STATS<br>Studio</h1>
        <p class="lead">From a data file to a finished report, step by step. Point, drag and read: no coding needed.</p>
      </div>
    </div>
  </div>
  <div class="shot"><img src="../../man/figures/01-landing.png" alt="The STATS Studio Home page"></div>
  <div class="flow">
    <div><b>1 &middot; Data</b>upload or pick a sample</div>
    <div><b>2 &middot; Prepare</b>clean and build columns</div>
    <div><b>3 &middot; Analyse</b>drag variables, read results</div>
    <div><b>4 &middot; Report</b>edit your text</div>
    <div><b>5 &middot; Export</b>report and R code</div>
  </div>
  <div class="foot"><span>statstudio &middot; version {VERSION}</span><span>Runs locally on your computer. Your data never leaves your machine.</span></div>
</div>

<section class="toc-page">
  <h2>Contents</h2>
  <p>Every piece of work follows the same path. Each chapter of this manual is one stop on it.</p>
  <ol class="toc">
    <li><a href="#c1"><b>1</b><span class="t"><strong>Start the app</strong>: install once, launch from R.</span><span class="pg">@@PG1@@</span></a></li>
    <li><a href="#c2"><b>2</b><span class="t"><strong>Home</strong>: your projects, the data library, dark mode.</span><span class="pg">@@PG2@@</span></a></li>
    <li><a href="#c3"><b>3</b><span class="t"><strong>New project and data</strong>: name it, add a file or a sample.</span><span class="pg">@@PG3@@</span></a></li>
    <li><a href="#c4"><b>4</b><span class="t"><strong>Data tab</strong>: Overview (check), Prepare (clean), Explore (look).</span><span class="pg">@@PG4@@</span></a></li>
    <li><a href="#c5"><b>5</b><span class="t"><strong>Analyses</strong>: pick a method, drag variables, read the result.</span><span class="pg">@@PG5@@</span></a></li>
    <li><a href="#c6"><b>6</b><span class="t"><strong>The analyses</strong>: what each of the six does.</span><span class="pg">@@PG6@@</span></a></li>
    <li><a href="#c7"><b>7</b><span class="t"><strong>Project page</strong>: chapters, row filters, notes, multiple testing.</span><span class="pg">@@PG7@@</span></a></li>
    <li><a href="#c8"><b>8</b><span class="t"><strong>Report</strong>: preview and edit your text.</span><span class="pg">@@PG8@@</span></a></li>
    <li><a href="#c9"><b>9</b><span class="t"><strong>Save and export</strong>: project folder, report, R code, data, project file.</span><span class="pg">@@PG9@@</span></a></li>
    <li><a href="#c10"><b>10</b><span class="t"><strong>Quick reference</strong>: routine, buttons, troubleshooting.</span><span class="pg">@@PG10@@</span></a></li>
  </ol>
  <div class="note">The top bar of the app always shows where you are: <b>STATS Studio</b> (back to Home), the project tabs <b>1 Data</b>, <b>2 Analyses</b>, <b>3 Report</b>, the <b>Data library</b> button, <b>Add analysis</b> and the moon button for the dark theme.</div>
  <figure><img src="{IMG}landing-light.png"><figcaption>The Home page: how it works at the top, your projects on the left, what you can do on the right.</figcaption></figure>
</section>

<section>
  <h2 id="c1">1. Start the app</h2>
  <p>You install the package once, then start the app from R whenever you want to work.</p>
  <ol class="steps">
    <li>Install <strong>R</strong> 4.1.0 or newer (RStudio or Positron is optional).</li>
    <li>In R, install the package once: <code>remotes::install_github("Poduval/statstudio")</code></li>
    <li>Launch: <code>statstudio::app()</code></li>
    <li>The app opens in your browser or the RStudio viewer. If it does not, copy the address printed in the R console (for example <code>http://127.0.0.1:1234</code>) into your browser.</li>
    <li>To stop: press <b>Esc</b> or <b>Ctrl+C</b> in the R console, or close R.</li>
  </ol>
  <div class="tip">No internet is needed after installation. There is no account and no server: everything runs on your computer.</div>
</section>

<section>
  <h2 id="c2">2. Home: your projects</h2>
  <p>The app opens on <b>Home</b>. Keep one project per study or data set.</p>
  <table>
    <tr><th>You see</th><th>What it does</th></tr>
    <tr><td><b>How it works</b> diagram</td><td>The five steps: New project, Add data, Prepare, Analyse, Export.</td></tr>
    <tr><td>Project list (left)</td><td>All your projects with data, analyses and last-saved time. Search by project or data name; newest first.</td></tr>
    <tr><td><span class="btn">Open</span> / <span class="btn">Continue</span></td><td>Open a project, or continue the one you were working on.</td></tr>
    <tr><td>Gallery (right)</td><td>What you can do, with goal filters: Describe, Compare groups, Find relationships, Discover groups, Visualise.</td></tr>
    <tr><td>Totals under the list</td><td>Number of projects, data size, saved analyses by type, preparation steps and chapters.</td></tr>
    <tr><td><span class="btn">⋮</span> menu of a project</td><td>Project folder, report (HTML, Quarto, R Markdown, Markdown), View R code, data (CSV), Project file (.ssproj), Duplicate, Delete project.</td></tr>
    <tr><td><span class="btn">Open a project file</span></td><td>Reopen a <code>.ssproj</code> file, for example from another computer.</td></tr>
    <tr><td>Moon button</td><td>Switch between light and dark theme. The app remembers your choice.</td></tr>
  </table>
  <div class="note">Projects save automatically on your computer. You never have to press Save to keep your work.</div>
</section>

<section>
  <h2 id="c3">3. New project and data</h2>
  <ol class="steps">
    <li>On Home press <span class="btn">New project</span> and type a name.</li>
    <li>Add data: drop in a file, or choose a built-in sample (<code>iris</code>, <code>mtcars</code>, <code>ToothGrowth</code>, <code>PlantGrowth</code>).</li>
    <li>Open <span class="btn">Import settings</span> if the file looks wrong: set the delimiter, the decimal mark and whether the first row holds column names.</li>
    <li>Continue: you land on the project's <b>Data</b> tab.</li>
  </ol>
  <div class="two">
    {fig("new-project.png", "New project: name it, then add a file or pick a sample.")}
    {fig("data-library.png", "The Data library: example data sets and what each is good for.")}
  </div>
  <h3>Files</h3>
  <p>CSV, TSV, TXT, TAB and DAT, up to 50 MB. The delimiter (comma, semicolon, tab or pipe) is detected automatically, and semicolon files are read with a decimal comma.</p>
  <h3>No data at hand? Use the Data library</h3>
  <p>Press <span class="btn">Data library</span> in the top bar. It lists the data of your saved projects plus 41 classic example data sets (from R's <code>datasets</code>, <code>MASS</code> and <code>survival</code> packages) with description, size, share of missing values and the methods each suits.</p>
  <ol class="steps">
    <li>Search, or filter by field.</li>
    <li>Press <span class="btn">View details</span> to see the columns and first rows.</li>
    <li>Press <span class="btn">Start project</span>.</li>
  </ol>
</section>

<section>
  <h2 id="c4">4. The Data tab</h2>
  <p>Every project has three tabs: <b>1 Data</b>, <b>2 Analyses</b> and <b>3 Report</b>. The Data tab has three parts. Work through them in this order.</p>
  <h3>4a. Overview: check how the data was read</h3>
  <p>You see the row and column counts, how many columns are numeric or categorical, the number of missing cells, and a table of all columns with their detected <b>type</b>.</p>
  <ol class="steps">
    <li>Click a column to see its details and a small plot on the right.</li>
    <li>If the type guess is wrong, choose <span class="btn">Treat as categorical</span> or <span class="btn">Treat as numeric</span>. Typical case: a numeric code such as <code>cyl</code> that really is a group label.</li>
    <li>Open <b>Preview the first rows</b> to check the raw values.</li>
  </ol>
  <div class="warn">The type decides where a column can be used. Numeric columns are measured and modelled; categorical columns define groups. A wrong type means the column is refused in the slot you want.</div>
  {fig("overview-full.png", "Data > Overview for the iris data.")}
</section>

<section>
  <h3>4b. Prepare: clean and build columns</h3>
  <p>Add steps that run before every analysis. They are saved with the project and written into the exported R code and report.</p>
  <table>
    <tr><th>Step</th><th>Use it to</th></tr>
    <tr><td>New (calculated) column</td><td>Compute a column from others.</td></tr>
    <tr><td>Transform</td><td>Change a column, for example a log.</td></tr>
    <tr><td>Bins</td><td>Turn a numeric column into groups.</td></tr>
    <tr><td>Merge categories</td><td>Combine several categories into one.</td></tr>
    <tr><td>Row filter</td><td>Keep only the rows you need, project-wide.</td></tr>
    <tr><td>Column filter</td><td>Drop columns you do not need.</td></tr>
  </table>
  <p>The result is shown underneath the form, so you can check each step.</p>
  {fig("data-prepare.png", "Prepare: a calculated column, with the result underneath.")}
  <div class="note">Prepare steps belong to the whole project. Row filters of a <em>chapter</em> (section 7) are applied after them.</div>

  <h3>4c. Explore: take a quick look</h3>
  <p>Pick one variable for a histogram or bar chart, or two for a scatter plot, box plot or grouped bar chart.</p>
  {fig("data-explore.png", "Explore: a quick scatter plot of two numeric variables.")}
  <div class="tip">Explore saves nothing. For a chart you want to keep in the report, use the Visualisation analysis.</div>
</section>

<section>
  <h2 id="c5">5. Run an analysis</h2>
  <ol class="steps">
    <li>Press <span class="btn">Add analysis</span> (top right of every project page). A window lists all analyses.</li>
    <li>Search by name or method (for example "t-test") or filter by goal, then click an analysis.</li>
    <li>The wizard opens as one page with three panes: the <b>variable list</b> (left), the <b>slots and options</b> (middle) and the <b>result</b> (right). Each pane scrolls on its own.</li>
    <li><b>Variables:</b> drag variables into slots, or click a variable and then a slot. Each slot says <em>required</em> or <em>optional</em> and which types it accepts.</li>
    <li><b>Options:</b> defaults are sensible. Change only what you need.</li>
    <li>Press <span class="btn">Preview</span>. You get a plain-language conclusion, a copyable methods paragraph, tables (download as CSV) and plots (download as PNG).</li>
    <li>Use <b>Plot options</b> to change titles, bins, trend lines and so on. Plots update at once. Add notes under the result if you like.</li>
    <li>Choose the chapter in <b>Save in</b> (or a new one) and press <span class="btn">Save to project</span>.</li>
  </ol>
  {fig("regression-1-variables.png", "The wizard with variables assigned to slots, here for a regression.")}
  <div class="note">Nothing is added to your project until you press <b>Save to project</b>. A variable of the wrong type is refused with a message that says what to change. To edit a saved item later, press <b>Edit</b> on it, change what you need and press <span class="btn">Update item</span>.</div>
</section>

<section>
  <h2 id="c6">6. The analyses</h2>
  <table>
    <tr><th>Analysis</th><th>Use it to</th><th>Slots</th></tr>
    <tr><td><b>Descriptive statistics</b></td><td>Means, spread, quartiles, frequency tables. Histogram, boxplot, Q-Q plot.</td><td>Variables (required, any type); Group by (optional)</td></tr>
    <tr><td><b>Hypothesis tests</b></td><td>Ten tests: one-sample, two-sample and paired t-tests, Wilcoxon / Mann-Whitney, F-test, Shapiro-Wilk, Kruskal-Wallis, chi-square, Fisher, McNemar.</td><td>Depends on the test: numeric variable, group, or two categorical variables</td></tr>
    <tr><td><b>ANOVA</b></td><td>Compare means across one or two factors, with post-hoc comparisons and assumption checks.</td><td>Response (numeric); Factors (one or two categorical)</td></tr>
    <tr><td><b>Correlation &amp; regression</b></td><td>No response: correlation matrix, tests, heatmap. With a response: linear model.</td><td>Variables; Response (optional)</td></tr>
    <tr><td><b>Clustering</b></td><td>k-means groups, elbow plot, cluster assignments (CSV).</td><td>Two or more numeric variables</td></tr>
    <tr><td><b>Visualisation</b></td><td>Scatter, line, bar, pie or box chart that you keep in the project.</td><td>X (required); Y, Colour by (optional)</td></tr>
  </table>
  <h3>Hypothesis tests: choosing</h3>
  <table>
    <tr><th>You want to compare</th><th>Use</th></tr>
    <tr><td>a mean with a value</td><td>One-sample t-test</td></tr>
    <tr><td>two groups, numeric outcome</td><td>Two-sample t-test (or Wilcoxon / Mann-Whitney if not normal)</td></tr>
    <tr><td>two measurements on the same subjects</td><td>Paired t-test</td></tr>
    <tr><td>three or more groups, not normal</td><td>Kruskal-Wallis</td></tr>
    <tr><td>whether data look normal</td><td>Shapiro-Wilk</td></tr>
    <tr><td>two categorical variables</td><td>Chi-square (Fisher if counts are small; McNemar if paired)</td></tr>
  </table>
  <div class="tip">Drop several variables into the test slot and the test runs for each one. The table then shows raw and adjusted p-values (Holm by default) so you are protected from false positives.</div>
  <div class="note">If a test does not fit the data (for example chi-square on a numeric column), the wizard explains what to change instead of failing silently. A chi-square table with expected counts below 5 gets a warning.</div>
  <div class="two">
    {fig("tests-3-results.png", "Test results: statistic, p-value, confidence interval.")}
    {fig("anova-3-results.png", "ANOVA table, post-hoc and checks.")}
  </div>
</section>

<section>
  <h3>Regression, clustering and visualisation results</h3>
  <div class="two">
    {fig("regression-4-results.png", "Regression: coefficients, model fit, ANOVA.")}
    {fig("clustering-4-scatter.png", "Clustering: cluster scatter on principal components.")}
  </div>
  {fig("visualisation-3-plot.png", "Visualisation: scatter, one colour per species.")}
  <h3>Handy options</h3>
  <ul class="check">
    <li><b>Descriptives:</b> choose the statistics to show and the decimal places.</li>
    <li><b>Tests:</b> alternative hypothesis (two-sided, less, greater), confidence level, equal variances.</li>
    <li><b>ANOVA:</b> interaction for two factors; post-hoc Tukey HSD, pairwise t-tests or pairwise Wilcoxon, with p-value adjustment.</li>
    <li><b>Regression:</b> any mix of numeric and categorical predictors; categories become dummy variables automatically. Correlation: Pearson, Spearman or Kendall.</li>
    <li><b>Clustering:</b> number of clusters <em>k</em>, standardise first (recommended for different scales), random starts and a seed so results can be reproduced.</li>
    <li><b>Visualisation:</b> chart type, titles, trend line, markers, horizontal bars, percentages.</li>
  </ul>
</section>

<section>
  <h2 id="c7">7. The Analyses tab: chapters</h2>
  <p>Every saved analysis lands in a <b>chapter</b> of your project. A chapter holds analyses and notes and has its own row filter.</p>
  {fig("project-full.png", "A project: chapter outline on the left, row filter and analyses on the right.")}
  <h3>Chapters</h3>
  <ul class="check">
    <li>Add, rename, reorder, duplicate and delete chapters from the outline.</li>
    <li><b>Duplicate</b> a chapter and change its filter to compare two subsets with identical analyses.</li>
    <li>Move items up and down, to another chapter, edit or delete them. A moved item uses the rows of its new chapter.</li>
  </ul>
  <h3>Row filters</h3>
  <p>Each chapter has a filter such as <em>Species is setosa</em> or <em>Sepal.Length &gt; 5</em>.</p>
  <table>
    <tr><th>Column type</th><th>Conditions</th></tr>
    <tr><td>Numeric</td><td>=, !=, &lt;, &lt;=, &gt;, &gt;=, is missing, is not missing</td></tr>
    <tr><td>Categorical</td><td>is, is not, is one of, is none of, is missing, is not missing</td></tr>
  </table>
  <p>With several conditions choose whether rows must match <b>all</b> or <b>any</b>. The card shows how many rows are used ("150 of 150 rows"). Change a filter and every analysis in the chapter is recomputed on the new rows.</p>
  <h3>Notes</h3>
  <p>Add a note to a chapter, or under any analysis, to record a decision or interpretation. Notes use Markdown (raw HTML is shown as text), can be edited in place and appear in the report.</p>
  <h3>Multiple testing</h3>
  <p>With two or more p-values in a chapter, a <b>Multiple testing in this chapter</b> card appears. It says how many false positives to expect by chance and lists each p-value with its adjusted value (Holm by default; Bonferroni or Benjamini-Hochberg selectable). The report includes the same table.</p>
</section>

<section>
  <h2 id="c8">8. The Report tab</h2>
  <p>The <b>3 Report</b> tab (or <span class="btn">Preview report</span> on the Analyses page) shows the report as it will be exported.</p>
  <ul class="check">
    <li><b>You can edit:</b> the title, an introduction, closing remarks, chapter titles, headings and notes.</li>
    <li><b>You can insert</b> a note anywhere in a chapter, and move chapters and items up or down.</li>
    <li><b>Locked:</b> everything R computed (conclusions, tables, figures, methods text).</li>
    <li>The <span class="btn">Export</span> menu downloads the report as HTML, Quarto, R Markdown or Markdown.</li>
  </ul>
  {fig("report-preview.png", "Report preview with edit buttons on your own text.")}
  <div class="note">Every analysis has a <b>Methods text</b> block written from what actually ran: the test, options, sample size and significance level. All of them are collected in the report's "Statistical methods" section, ready to paste into a manuscript.</div>
</section>

<section>
  <h2 id="c9">9. Save and export</h2>
  <p>Projects save automatically. To take work out of the app, open the <span class="btn">⋮</span> menu of a project row on Home.</p>
  {fig("export-menu.png", "The three-dot menu of a project.")}
  <table>
    <tr><th>Menu entry</th><th>You get</th></tr>
    <tr><td><b>Project folder</b></td><td>A zip with a folder named after the project: the source data as <code>.csv</code>, <code>1_data.R</code> (reads it and prepares the data), <code>data.RData</code> (prepared data as <code>data</code>), <code>2_analysis.R</code> (the analyses, base R), <code>3_report.qmd</code> with <code>figures/</code>, <code>3_report.html</code> and <code>&lt;name&gt;.Rproj</code> (double-click to open in RStudio).</td></tr>
    <tr><td><b>Report (HTML)</b></td><td>One self-contained file: chapters, conclusions, numbered tables and figures, notes, and a methods and reproducibility appendix (data fingerprint, R and package versions). Prints cleanly to PDF from the browser.</td></tr>
    <tr><td><b>Quarto / R Markdown / Markdown</b></td><td>The same report as editable text with a <code>figures/</code> folder.</td></tr>
    <tr><td><b>View R code</b></td><td>A base-R script that reproduces the project. Use the copy icon to put it on the clipboard.</td></tr>
    <tr><td><b>Data (CSV)</b></td><td>The data with the column types you chose.</td></tr>
    <tr><td><b>Project file (.ssproj)</b></td><td>One file with data, types, chapters, filters, analyses and notes. Reopen it with <span class="btn">Open a project file</span> on Home, also on another computer.</td></tr>
    <tr><td><b>Duplicate / Delete project</b></td><td>Copy a project, or remove one you no longer need.</td></tr>
  </table>
  <div class="tip">The R code needs only base R, not statstudio. Run it section by section to learn how what you did on screen is written in R, then extend it with your own code.</div>
</section>

<section>
  <h2 id="c10">10. Quick reference</h2>
  <h3>Recommended routine</h3>
  <ol class="steps">
    <li><b>Home</b> &rarr; New project (or Data library &rarr; Start project).</li>
    <li><b>Data &gt; Overview:</b> fix column types.</li>
    <li><b>Data &gt; Prepare:</b> add columns, filters, bins.</li>
    <li><b>Data &gt; Explore:</b> look at the variables.</li>
    <li><b>Add analysis</b> &rarr; drag variables &rarr; Preview &rarr; Save to project.</li>
    <li><b>Analyses:</b> organise chapters, set row filters, add notes.</li>
    <li><b>Report:</b> edit your text, then export.</li>
    <li><b>Home &gt; &#8942;:</b> Project folder to continue in R.</li>
  </ol>
  <h3>Troubleshooting</h3>
  <table>
    <tr><th>Problem</th><th>What to do</th></tr>
    <tr><td>Numbers show as text, or a variable is refused in a slot</td><td>Data &gt; Overview: click the column and change its type.</td></tr>
    <tr><td>Numbers have a comma as decimal</td><td>New project &gt; Import settings: set the decimal mark.</td></tr>
    <tr><td>Columns are merged into one</td><td>Import settings: set the delimiter.</td></tr>
    <tr><td>The first row is shown as data</td><td>Import settings: say the first row holds column names.</td></tr>
    <tr><td>The browser did not open</td><td>Copy the address printed in the R console.</td></tr>
    <tr><td>A test cannot run</td><td>Read the message in the wizard; it says which variable or option to change.</td></tr>
    <tr><td>A result looks different after filtering</td><td>Check the chapter's row filter and the project's Prepare steps.</td></tr>
  </table>
  <h3>Good to know</h3>
  <ul class="check">
    <li>STATS Studio is for basic, routine analyses. It has no logistic regression, mixed models, Bayesian methods, factor analysis or hierarchical clustering. Add those in R, starting from the exported script.</li>
    <li>It reads delimited text files (CSV, TSV, TXT, TAB, DAT) up to 50 MB.</li>
    <li>Plots in the exported script are simplified versions of those in the app.</li>
    <li>More detail: <code>https://poduval.github.io/statstudio/</code></li>
  </ul>
</section>
"""

CHAPTERS = [(1, "Start the app"), (2, "Home: your projects"), (3, "New project and data"), (4, "The Data tab"),
            (5, "Run an analysis"), (6, "The analyses"), (7, "The Analyses tab: chapters"),
            (8, "The Report tab"), (9, "Save and export"), (10, "Quick reference")]

HTML = f"<!DOCTYPE html><html lang='en'><head><meta charset='utf-8'><title>STATS Studio user manual</title><style>{CSS}</style></head><body>{MANUAL}</body></html>"


def print_pdf(chrome: str, html: str, out: str) -> None:
    # temp page next to this script so the relative image paths resolve
    fd, tmp = tempfile.mkstemp(suffix=".html", prefix=".tmp-", dir=HERE)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(html)
        subprocess.run(
            [chrome, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
             "--generate-pdf-document-outline",
             "--allow-file-access-from-files", "--virtual-time-budget=5000",
             f"--print-to-pdf={out}", Path(tmp).as_uri()],
            check=True, capture_output=True,
        )
    finally:
        os.unlink(tmp)


def chapter_pages(pdf: str) -> dict:
    """Page number (1-based) of each numbered chapter heading, searched after the contents page."""
    reader = PdfReader(pdf)
    found = {}
    for i, page in enumerate(reader.pages):
        if i < 2:  # cover and contents
            continue
        text = " ".join((page.extract_text() or "").split())
        for n, title in CHAPTERS:
            if n not in found and f"{n}. {title}" in text:
                found[n] = i + 1
    return found


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--chrome", default=CHROME)
    ap.add_argument("--out", default=str(HERE / "STATS-Studio-User-Manual.pdf"))
    args = ap.parse_args()

    def fill(pages: dict) -> str:
        out = HTML
        for n, _ in CHAPTERS:
            out = out.replace(f"@@PG{n}@@", str(pages.get(n, "")))
        return out

    print_pdf(args.chrome, fill({}), args.out)  # pass 1: find the pages
    pages = chapter_pages(args.out)
    print_pdf(args.chrome, fill(pages), args.out)  # pass 2: contents with page numbers
    missing = [n for n, _ in CHAPTERS if n not in pages]
    if missing:
        print(f"warning: no page found for chapters {missing}", file=sys.stderr)
    print(f"wrote {args.out} ({len(PdfReader(args.out).pages)} pages)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
