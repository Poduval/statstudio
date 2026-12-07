---
name: add-dataset
description: Add a built-in example data set to the STATS Studio Data library (core-datasets) with its description, field and suggested analyses, and test it. Use when the user asks for another example/sample data set in the library.
---

# Add a data set to the Data library

The catalogue is `.dataset_specs` in `R/core-datasets.R`: one list per data set `list(id, package, title, field, about, good_for)`. Rows, columns, numeric/categorical counts and missing share are measured at load (`dataset_library()`), never typed. Read `R/core-datasets.R` and `tests/testthat/test-datasets.R` first.

1. **Choose**: only data from packages the app may rely on (`datasets`, `MASS`, `survival`, already in the catalogue; a new package is a new dependency: tell the user, put it in `Suggests` and guard with `library_pkg_ok()`). The data must be a data frame (or convert in `tidy_library_data()`), have a clear licence/provenance, and fit the app (rows and columns that stay responsive).
2. **Spec**: add the entry in the style of its neighbours:
   - `id`: the object name in the package; `title`: plain-language name; `field`: reuse an existing field (Biology, Medicine, Engineering, ...) unless a new one is really needed (it becomes a filter);
   - `about`: one or two factual sentences with the source and year when known; `good_for`: comma-separated analyses the app really offers (check names in `analysis_registry()`; avoid promising what it cannot do).
3. **Check it loads**: `load_library_dataset("<id>")` returns a tidy data frame; types are detected sensibly (`core-data-profile.R`: integer codes that are categories, e.g. cylinders, may need a note like the mtcars entry or a conversion in `tidy_library_data()`), no list or matrix columns, no all-NA columns.
4. **Tests**: `test-datasets.R` already checks that every entry loads and profiles and that search finds it; update the expected count if the test fixes one, and add a search case if it adds a new field.
5. **Docs**: `NEWS.md` bullet; the README/article text if it lists the data sets. If the new set changes a screenshot of the library, run `/update-screenshots`.
6. Run `Rscript --vanilla -e 'devtools::test(filter = "datasets")'`, then `/check-package`.
