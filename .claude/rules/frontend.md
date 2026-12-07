---
paths:
  - "inst/stat-studio/www/**"
  - "R/studio-ui.R"
  - "R/ui-*.R"
---
# Front end (hand-written HTML/CSS/JS)

- No CDN, no Bootstrap, no npm build, no icon fonts. Plain scripts, no modules. Use `/add-frontend-asset` for new files.
- A new file under `www/` is not used until its stem is listed in `.studio_css` or `.studio_js` in `R/studio-ui.R`, in load order. CSS order: `tokens` -> `base` -> `layout` -> `components` -> `wizard` -> `results` -> `project` -> `report` -> `dark`. `theme-init.js` is the only script loaded in `<head>`.
- Colours and spacing are variables in `tokens.css`, overridden in `dark.css`; do not hard-code colours in component rules. Report rules stay scoped to `.report`.
- R <-> JS names: custom messages are `studio:<name>` and handlers take exactly one argument; the R sender (`session$sendCustomMessage`) and the JS handler must both exist. Inputs sent from JS (`Shiny.setInputValue`, `data-set-input`) need an R reader. Changing a name means changing both sides and the R <-> JS table in `dev/CODEBASE.md`.
- Every id built in a module UI goes through `ns()`; ids are unique per page (views are all in the DOM at once).
- Accessibility: visible `:focus-visible` styles, `aria-*` on custom controls, a keyboard alternative to drag-and-drop, `aria-label` on icon-only buttons, respect `prefers-reduced-motion`. Check with `/a11y-check`.
- Icons are inline SVG paths in `.icon_paths` (`R/ui-icons.R`), used via `studio_icon(name, size)`.
- Verify in the browser in light and dark themes (`/qa-app`); say so if you cannot.
