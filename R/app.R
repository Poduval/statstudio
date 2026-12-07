#' @title STATS Studio
#' @description Interactive, no-code statistical workbench: upload a data
#'   set, inspect it, then run descriptives, hypothesis tests, ANOVA,
#'   correlation and regression, or k-means clustering with guided wizards.
#' @details
#'   Projects are autosaved while you work, to the folder
#'   `tools::R_user_dir("statstudio", "data")`. Saved projects can be deleted
#'   from the project list in the app. Use
#'   `options(statstudio.workspace = "path")` to save them elsewhere, or
#'   `options(statstudio.workspace = FALSE)` to turn autosave off. Set the
#'   option before calling `app()`.
#'
#'   Uploads are limited to 50 MB; change the limit with
#'   `options(statstudio.max_upload_mb = 200)`. Each session gets its own
#'   in-memory project, but saved projects share one workspace folder, so
#'   set a separate `statstudio.workspace` (or turn autosave off) when several
#'   people use one server. See the "Running STATS Studio on a server" article.
#' @return Called for its side effect of running the app; returns `NULL`
#'   invisibly when the app stops.
#' @export
#' @examples
#' if (interactive()) {
#'   statstudio::app()
#' }
app <- function() {
  path <- system.file("stat-studio", package = "statstudio")
  if (!nzchar(path)) {
    stop("STATS Studio not found, try re-installing `statstudio`.", call. = FALSE)
  }
  runApp(path, display.mode = "normal")
  invisible(NULL)
}
