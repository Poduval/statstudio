# ==== Project: the saved project folder ====
# "Save project" on the Projects page gives one folder named after the project:
#
#   <name>/
#     <data>.csv         the source data (as imported)
#     1_data.R           reads the .csv, sets column types, applies the data
#                        preparation steps and saves data.RData
#     data.RData         the prepared data (object `data`)
#     2_analysis.R       loads data.RData and runs every analysis (base R only)
#     3_report.qmd       the report as Quarto (or .Rmd), with its figures/ folder
#     3_report.html      the self-contained report
#     <name>.Rproj       RStudio project file: double-click to open the folder in RStudio
#
# Delivered as one zip so any browser can download it. Pure R, no Shiny.

#' Write a minimal RStudio project file (opens the folder as a project).
#' @noRd
write_rproj <- function(path) {
  writeLines(c(
    "Version: 1.0", "",
    "RestoreWorkspace: No", "SaveWorkspace: No", "AlwaysSaveHistory: No", "",
    "EnableCodeIndexing: Yes", "UseSpacesForTab: Yes", "NumSpacesForTab: 2",
    "Encoding: UTF-8", "",
    "RnwWeave: Sweave", "LaTeX: pdfLaTeX"
  ), path, useBytes = TRUE)
}

#' Write the project folder into `dir` (created); returns the file names.
#' @param format `"qmd"` or `"rmd"`: the text version of the report.
#' @noRd
write_project_folder <- function(project, dir, format = c("qmd", "rmd"), cache = NULL) {
  format <- match.arg(format)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  base <- slugify(project@name)
  if (!nzchar(base)) base <- "project"

  write_data_csv(project, file.path(dir, script_data_file(project)))
  write_script(project, file.path(dir, "1_data.R"), cache, part = "data")

  env <- new.env(parent = emptyenv())
  assign("data", project_data(project), envir = env)
  save(list = "data", envir = env, file = file.path(dir, "data.RData"))

  write_script(project, file.path(dir, "2_analysis.R"), cache, part = "analysis")

  md <- write_markdown_files(project, dir, format, cache, doc_name = "3_report")
  write_report(project, file.path(dir, "3_report.html"), cache)
  write_rproj(file.path(dir, paste0(base, ".Rproj")))

  files <- c(script_data_file(project), "1_data.R", "data.RData", "2_analysis.R", md,
             "figures", "3_report.html", paste0(base, ".Rproj"))
  files[file.exists(file.path(dir, files))]
}

#' Write the project folder as a zip (the folder is the zip's only entry).
#' @noRd
write_project_folder_zip <- function(project, path, format = c("qmd", "rmd"), cache = NULL) {
  format <- match.arg(format)
  root <- tempfile("project-export-")
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  name <- slugify(project@name)
  if (!nzchar(name)) name <- "project"
  write_project_folder(project, file.path(root, name), format, cache)
  zip_files(path, root, name)
}
