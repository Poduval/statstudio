# User manual (PDF)

`STATS-Studio-User-Manual.pdf` is the STATS Studio user manual: the journey through the app (start, Home, new project and data, Data tab, running an analysis, the six analyses, chapters and row filters, Report, export) with the buttons and what they do, tips, a troubleshooting table and screenshots.

## Rebuild

```sh
python3 build_user_manual.py            # writes STATS-Studio-User-Manual.pdf next to the script
python3 build_user_manual.py --out manual.pdf --chrome /path/to/chrome
```

- Needs Google Chrome (used headless to print the PDF) and `pypdf` (finds the page numbers for the table of contents; the script prints twice).
- The manual text is inside `build_user_manual.py` (the `MANUAL` string); edit it there and re-run.
- Screenshots are read from `vignettes/articles/images/`, so run the script from a checkout of the repository.

Nothing here is used by the package (`dev/` is in `.Rbuildignore`).
