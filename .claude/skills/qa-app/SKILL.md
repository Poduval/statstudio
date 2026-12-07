---
name: qa-app
description: Functional and design QA of the running STATS Studio app in a real browser - every view and every analysis wizard end to end (assign variables, run, every result tab, save to project, report), console/JS/HTTP errors, Shiny output errors, broken images, duplicate ids, layout overflow, light/dark and mobile viewports, plus a static check that every UI id has a server counterpart and every JS message has an R sender. Not the testthat unit tests. Use after UI/CSS/JS/wizard/module changes, before a release, or when asked to test, QA, smoke-test or check the app for broken UI.
disable-model-invocation: true
---

# Functional and design QA of the app

`testthat` already covers engines, plots and `testServer` logic. This skill covers what those cannot: **the assembled app in a real browser**. Run from the repo root. The tool is [smoke.js](smoke.js) (dev-only; drives headless Chrome through `puppeteer-core`, which is already installed in `dev/screenshots/node_modules`).

## Hard rules

- Test the **working tree**, with an **empty scratch workspace** (`options(statstudio.workspace = tempfile("ws"))`), so the user's own projects are never read, shown or changed. Use only built-in sample data (iris); never user uploads.
- Report faithfully. Every finding comes with where (view / viewport) and what. A harness limitation is not an app bug: look at the screenshot before you call something a bug, and say which it was.
- Fix only what the user asked for. By default **report** findings; fix obvious, small, clearly-in-scope ones only when asked, and re-run afterwards. Never "fix" by loosening the check.
- Do not commit. Stop the app and remove scratch files when done (`pkill -f "port=4321"`).

## Phase 1 - Static wiring (no browser)

Cheap checks that catch UI/server mismatches. Use `grep` plus reading; list every mismatch with `file:line`.

1. **Module pairs.** Each `mod_<name>_ui` has a `mod_<name>_server` and both are called from `R/studio-ui.R` / `R/studio-server.R` (or the parent module) with the **same id**.
2. **Outputs.** Every `uiOutput/plotOutput/tableOutput/textOutput/verbatimTextOutput(ns("x"))` has `output$x` in the matching server; every `output$x` has a UI slot. (Dynamic ids built with `paste0` are checked by hand.)
3. **Inputs.** Every `input$x` read in a server exists as an input in the UI (`ns("x")`) or is set by JS (`Shiny.setInputValue("x")`, `data-set-input`, `data-roles-input`). Inputs defined in the UI and never read are dead (report).
4. **Messages.** Every `session$sendCustomMessage("name")` has a `Shiny.addCustomMessageHandler("name")` in `inst/stat-studio/www/js/*.js`, and vice versa. They are also listed in `dev/CODEBASE.md`.
5. **Views.** Every value of `studio_views()` has a view container in the UI and is reachable (nav button, breadcrumb or `data-set-input="studio_nav"` somewhere). Every `data-value` used with `studio_nav` is a valid view.
6. **Assets.** Every `www/css|js` file is loaded by the page head; every `url(...)`/`src` in CSS/JS/R resolves to a file in `www/`; `node --check` passes for each JS file.
7. **Analyses.** For each analysis in `analysis_registry()`: a non-empty title, description, icon that exists in the icon set, `info` and method-info entries, each role has label + hint, and `script` is not `NULL`.
8. **Ids.** `help_tip()` ids are content hashes (`tip-%08x`, `R/ui-components.R`), so two tips with the **same text** produce the same DOM id. The browser run reports this as "duplicate id".

## Phase 2 - Live app, browser run

1. **Prepare** (once): `npm install` in `dev/screenshots/` if `node_modules` is missing. Chrome is auto-detected (else `CHROME_PATH`).
2. **Dump the flows from the registry**, so new analyses are covered automatically:
   ```sh
   Rscript --vanilla -e 'suppressMessages(pkgload::load_all(".", quiet=TRUE)); r <- lapply(analysis_registry(), function(a) list(id=a@id, roles=lapply(a@roles, function(x) list(name=x@name, accepts=x@accepts, multiple=x@multiple, required=x@required)))); cat(jsonlite::toJSON(r, auto_unbox=TRUE), file="<scratch>/flows.json")'
   ```
3. **Start the app** in the background (scratch workspace, fixed port) and wait for `curl -s localhost:4321` to answer:
   ```sh
   Rscript --vanilla -e 'options(statstudio.workspace=tempfile("ws")); pkgload::load_all(".", quiet=TRUE); shiny::runApp(statstudio:::studio_app(), port=4321, launch.browser=FALSE)' > <scratch>/app.log 2>&1 &
   ```
4. **Run**: `node .claude/skills/qa-app/smoke.js --port 4321 --flows <scratch>/flows.json --out <scratch>/qa --shots`
   It runs three setups - desktop light 1400x900, laptop dark 1024x768, mobile light 390x844 - and in each one visits landing, data library, new project, loads iris, dataset view, then **every analysis wizard end to end** (fills every role, runs, opens every result tab, saves to the project), then project and report, and back to landing. After each step it records:
   - JS exceptions, `console.error`, failed requests, HTTP >= 400
   - Shiny output errors and error notifications on screen
   - broken or empty images/plots
   - duplicate DOM ids
   - horizontal page overflow and elements wider than the viewport
   - buttons without text/label, inputs without a label (accessibility)
   - the app staying busy for over 30 s, and a wizard giving no result tabs
   Output: one JSON line per finding (`sev` = critical/major/minor, `where`, `what`), deduplicated per setup, and a `SUMMARY` line. Exit code 1 if any critical/major finding.
5. **Look at the screenshots** (`--shots`, full-page PNGs in the output folder) for the failing steps **and** a sample of passing ones (one per view, one per analysis, the dark and the mobile ones): check alignment, clipped or overlapping text, unreadable contrast in dark mode, cramped mobile layout, empty plots, stray toasts or spinners. A fixed footer overlapping content in a *full-page* shot is a screenshot artefact; judge it in a normal viewport shot.
6. **Stop the app**: `pkill -f "port=4321"`; check `app.log` for R warnings and errors printed during the run (they do not always reach the browser).

## Phase 3 - Interaction checks beyond the generic flow

The generic flow only clicks through the happy path. Spot-check these with small puppeteer snippets or by reading the code, and report each as pass / fail / not covered:

- **Error paths:** run an analysis with missing required roles (the issues box explains why, no crash); a variable of the wrong type (rejected with a message); a dataset with NAs, one column, one row, constant columns, all-missing column.
- **Roles:** drag-and-drop and click-to-assign, removing a chip (x), replacing a variable, search box filter, role types respected.
- **Options:** change every option of an analysis once (each `options_ui` input) and re-run; options that toggle other options show/hide them.
- **Project:** reorder/rename/delete a chapter or item, filters and data-preparation steps (new column, transform, bin, merge categories, row/column filters) change results, multiple-testing adjustment, notes Markdown rendering (unsafe HTML is stripped).
- **Export:** report preview, HTML report, Markdown zip, R script (`parse()` the script and, for iris, run it in a clean session), project save and load (`.ssproj` round trip), project folder zip.
- **Persistence:** reload the page; the project appears on the landing page (autosave); switching projects shows the right data.
- **Data input:** CSV upload with odd encodings/separators, sample data sets, the Data library (descriptions).
- **Theme and responsive:** dark-mode toggle, keyboard focus visible, Tab order through a wizard, no layout break at 390 / 768 / 1024 / 1920 px wide, long variable names truncate instead of overflowing.
- **Concurrency:** two browser tabs on one server (sessions do not share project state).

Use Phase 3 to extend `smoke.js` when a check is worth keeping (add a `step(...)` block); keep it generic and registry-driven.

## Phase 4 - Report

| Area | Result | Evidence |
|---|---|---|
| Static wiring | pass / N mismatches | `file:line` list |
| Views (x3 setups) | pass / findings | step names |
| Analyses (each wizard x3 setups) | pass / findings | analysis id |
| Console / network | N errors | messages |
| Layout / design | findings | screenshot name + what |
| Accessibility | N unlabeled controls | element ids |
| Phase 3 spot checks | pass / fail / not covered | what was tried |

Then: findings grouped by severity with the likely cause and file to change; items you judged to be harness limitations (and why); what was not covered. If a view or wizard is slow, use the `shiny-r-optimize` skill. Suggest `/clean-repository` or `/check-package` afterwards, and `/update-screenshots` if the UI changed (note: `dev/screenshots/shoot.js` and `shoot-docs.js` must follow the current page structure; verify their selectors still exist in `R/`).

## Regression list

Fixed after the first run (2026-12); if the harness reports any of them again, it is a regression:

- `GET /favicon.ico` 404: the page head links `studio/favicon.svg`.
- Duplicate DOM id `tip-...`: the wizard's "Variable roles" tip is built once per analysis; it now gets `ns("roles_tip")`. Any `help_tip()` rendered in a repeated UI needs an explicit `id`.
- Mobile (390 px): import settings grid (`components.css`) and the project item header/actions (`project.css`) now shrink and wrap.
