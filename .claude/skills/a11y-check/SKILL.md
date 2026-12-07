---
name: a11y-check
description: Accessibility audit of the running STATS Studio app - keyboard operation, focus order and visibility, labels and roles, colour contrast in light and dark, reduced motion, zoom, plots and drag-and-drop alternatives. Use after UI/CSS/JS changes, before a release, or when asked about accessibility, keyboard use or contrast.
disable-model-invocation: true
---

# Accessibility check

`/qa-app` covers functionality, layout and console errors; this skill covers accessibility (aim: WCAG 2.2 AA). It reuses the same harness: headless Chrome through `puppeteer-core` in `dev/screenshots/node_modules`, app started with an empty scratch workspace (`options(statstudio.workspace = tempfile("ws"))`) and built-in sample data only. Report findings with where (view / viewport) and what; by default do not fix. Do not commit; stop the app and remove scratch files after (`pkill -f "port=4321"`).

## Static checks (grep and read `R/ui-*.R`, `R/mod-*-ui.R`, `inst/stat-studio/www`)
- Every `<img>` and plot output has alt text or an equivalent text (the plot's table/summary is the text alternative: say where it is).
- Every input has a visible `<label>` or `aria-label`; icon-only buttons have `aria-label`/`title`; the `<dialog>` elements (picker, code view) have an accessible name and focus returns to the opener.
- Landmarks and headings: one `h1` per view, no skipped levels; `lang` set on `<html>`; the view switch updates the document title or moves focus to the new view heading; toasts use `role="status"` or `aria-live`.
- CSS: no `outline: none` without a replacement `:focus-visible` style; `prefers-reduced-motion` honoured; sizes in `rem` so zoom works; targets >= 24 px.

## Browser checks (per view: landing, new, datasets, dataset, overview tabs, project, report, each wizard)
1. **Keyboard only**: Tab through the view; every control is reachable, order follows the visual order, focus is always visible, no keyboard trap, Escape closes dialogs and menus, Enter/Space activate buttons and chips.
2. **Drag and drop**: the wizard's variable assignment (`dnd.js`) must have a keyboard/click alternative (e.g. select + assign). If not, that is the top finding.
3. **Contrast**: compute contrast of text, placeholders, borders of inputs and focus rings against their background in light and dark themes (tokens in `css/tokens.css`, `css/dark.css`); 4.5:1 for text, 3:1 for large text and UI components. Include disabled states, chips, badges, plot colours (`studio_palette()` should stay distinguishable without colour alone: markers, line types).
4. **Zoom and reflow**: 200 % zoom and a 320 px wide viewport without horizontal scrolling or clipped content.
5. **Screen reader semantics** (accessibility tree via `page.accessibility.snapshot()`): names, roles and states for tabs (`aria-selected`), toggles (`aria-pressed`/`aria-expanded`), tables (headers with `scope`), the step numbers in the project nav (`aria-current`).
6. **Motion**: emulate `prefers-reduced-motion: reduce`; no essential animation remains.

## Report
Table: finding / WCAG criterion / view / severity (blocker, major, minor) / suggested fix and file. Say what was not checked (a real screen reader was not run). Fixes, when asked, go through `/add-frontend-asset` rules; re-run the affected checks after.
