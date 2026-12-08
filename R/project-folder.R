# ==== Project: the saved project folder ====
# "Save project" on the Projects page gives one folder named after the project:
#
#   <name>/
#     <name>.R             the full R code (base R only)
#     <name>.RData         the prepared data (object `data`: steps and column types applied)
#     <name>-report.html   the self-contained report
#     <name>.qmd           the same report as Quarto (or .Rmd), with its figures/ folder
#     <name>.Rproj         RStudio project file: double-click to open the folder in RStudio
#     <name>.csv           only when the data is too large to be embedded in the R code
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

  write_script(project, file.path(dir, paste0(base, ".R")), cache)

  data <- project_data(project)
  env <- new.env(parent = emptyenv())
  assign("data", data, envir = env)
  save(list = "data", envir = env, file = file.path(dir, paste0(base, ".RData")))

  write_rproj(file.path(dir, paste0(base, ".Rproj")))

  write_report(project, file.path(dir, paste0(base, "-report.html")), cache)

  md <- write_markdown_files(project, dir, format, cache)
  files <- c(paste0(base, ".R"), paste0(base, ".RData"), paste0(base, ".Rproj"), paste0(base, "-report.html"), md, "figures")

  if (!script_embeds_data(project)) {
    csv <- script_data_file(project)
    write_data_csv(project, file.path(dir, csv))
    files <- c(files, csv)
  }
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
