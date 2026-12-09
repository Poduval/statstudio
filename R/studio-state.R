# ==== Shared app state ====
# One state object per session, created in studio_server() and passed
# explicitly to modules. No global variables.
#
# The document is a `Project` (project-model.R). `rv$project` is replaced
# (never mutated) on every edit; `rv$data` is the typed dataset and only
# changes when the dataset or a type override does, so views that only need
# the data do not re-render on every project edit.

# Data with more rows than this start with automatic updating off (the user can
# switch it on): every change would recalculate results on a lot of data.
.auto_max_rows <- 200000L

#' @return List with `rv` (reactiveValues: project, data, active, view,
#'   reset, edit, project_id (workspace file id), workspace (bumped when the
#'   workspace folder changes), dataset (the data set whose detail page is
#'   open)), reactives (`project`, `data`, `active`, `chapter_data`), a
#'   result `cache`, `saved` (what the autosave has already written), and helpers to change them.
#' @noRd
studio_state <- function() {
  rv <- reactiveValues(project = NULL, data = NULL, active = NULL,
                       view = "landing", reset = 0L, edit = NULL,
                       project_id = NULL, workspace = 0L, dataset = NULL)
  cache <- new_result_cache()
  # the project and id last written to (or opened from) the workspace, so the
  # autosave skips a project that is already saved
  saved <- new.env(parent = emptyenv())

  project <- reactive(rv$project)
  data <- reactive({
    req(rv$data)
    rv$data
  })
  active <- reactive(rv$active)
  # Is the project page updated automatically? The project's own choice, else
  # by the size of the data.
  auto <- reactive({
    req(rv$project, rv$data)
    a <- rv$project@auto_update
    if (is.na(a)) nrow(rv$data) <= .auto_max_rows else isTRUE(a)
  })

  # Active chapter's rows after its filter (see chapter_data()).
  active_chapter_data <- reactive({
    req(rv$project, rv$active)
    ch <- tryCatch(project_get_chapter(rv$project, rv$active), error = function(e) NULL)
    req(ch)
    chapter_data(rv$project, ch, base = rv$data)
  })

  # Write the open project to the workspace now, unless it is already saved.
  # Called before it is replaced, so an edit made within the autosave debounce
  # (which only ever sees the newest project) is not lost. Best effort.
  flush_save <- function() {
    p <- isolate(rv$project)
    id <- isolate(rv$project_id)
    if (is.null(p) || is.null(id)) return(invisible(FALSE))
    if (identical(id, saved$id) && identical(p, saved$project)) return(invisible(FALSE))
    ok <- tryCatch(!is.null(workspace_save(p, id)), error = function(e) FALSE)
    if (ok) {
      saved$project <- p
      saved$id <- id
      rv$workspace <- isolate(rv$workspace) + 1L
    }
    invisible(ok)
  }
  clear_cache <- function() rm(list = ls(cache, all.names = TRUE), envir = cache)
  bump_reset <- function() rv$reset <- isolate(rv$reset) + 1L

  # Keep `active` pointing at a chapter that exists; create one if none does.
  ensure_chapter <- function() {
    p <- isolate(rv$project)
    if (is.null(p)) return(invisible())
    if (!length(p@chapters)) {
      p <- project_add_chapter(p, "Chapter 1")
      rv$project <- p
    }
    ids <- vapply(p@chapters, function(ch) ch@id, character(1))
    active <- isolate(rv$active)
    if (is.null(active) || !active %in% ids) rv$active <- ids[[1L]]
    invisible()
  }

  list(
    rv = rv,
    project = project,
    data = data,
    active = active,
    auto = auto,
    set_auto = function(value) {
      p <- isolate(rv$project)
      p@auto_update <- isTRUE(value)
      rv$project <- p
    },
    chapter_data = active_chapter_data,
    cache = cache,
    saved = saved,
    has_data = function() !is.null(rv$project),
    # Start a new project from an imported data frame. `name` is the project
    # name (the data name when empty).
    set_data = function(df, data_name, go = TRUE, name = data_name) {
      name <- trimws(as.character(name)[[1L]])
      if (is.na(name) || !nzchar(name)) name <- data_name
      p <- Project(df, name = name, data_name = data_name)
      p <- project_add_chapter(p, "Chapter 1")
      flush_save()
      clear_cache()
      rv$project <- p
      rv$project_id <- new_project_id(name)
      rv$data <- project_data(p)
      rv$active <- p@chapters[[1L]]@id
      bump_reset()
      if (go) rv$view <- "overview"
    },
    # Replace the whole project, e.g. one opened from a file. `id` is its
    # workspace id (a new one when it does not come from the workspace).
    set_project = function(p, view = "project", id = NULL) {
      flush_save()
      clear_cache()
      rv$project <- p
      rv$project_id <- id %||% new_project_id(p@name)
      if (!is.null(id)) {
        saved$project <- p
        saved$id <- id
      }
      rv$data <- project_data(p)
      rv$active <- NULL
      ensure_chapter()
      bump_reset()
      if (!is.null(view)) rv$view <- view
    },
    set_override = function(var, type) {
      p <- isolate(rv$project)
      ov <- p@overrides
      ov[[var]] <- type
      p@overrides <- ov
      rv$project <- p
      rv$data <- project_data(p)
      bump_reset()
    },
    # Change the data preparation steps: `fn(project) -> project`. Columns may
    # appear or vanish, so the data is rebuilt and the wizards are reset.
    update_prep = function(fn) {
      p <- fn(isolate(rv$project))
      rv$project <- p
      rv$data <- project_data(p)
      ensure_chapter()
      bump_reset()
    },
    # Apply `fn(project) -> project` to the current project.
    update = function(fn) {
      rv$project <- fn(isolate(rv$project))
      ensure_chapter()
    },
    set_active = function(chapter_id) rv$active <- chapter_id,
    # Open an existing item in its analysis wizard. The wizard reacts to
    # `rv$edit` (the `n` counter makes re-opening the same item fire again).
    open_item = function(chapter_id, item_id) {
      item <- project_get_item(isolate(rv$project), chapter_id, item_id)
      if (item@type != "analysis") stop("Only analyses can be edited.", call. = FALSE)
      rv$active <- chapter_id
      rv$edit <- list(chapter = chapter_id, item = item_id, analysis = item@analysis_id,
                      n = (isolate(rv$edit)$n %||% 0L) + 1L)
      rv$view <- paste0("wiz-", item@analysis_id)
    },
    project_id = function() rv$project_id,
    workspace_changed = function() rv$workspace <- isolate(rv$workspace) + 1L,
    ensure_chapter = ensure_chapter,
    bump_reset = bump_reset,
    # Open the detail page of one data set: `source` is "library" (id is the
    # data set) or "project" (id is a saved project that uses the data).
    show_dataset = function(source, id) {
      rv$dataset <- list(source = source, id = id)
      rv$view <- "dataset"
    },
    go = function(view) rv$view <- view
  )
}

#' Views the router accepts.
#' @noRd
studio_views <- function() {
  c("landing", "new", "datasets", "dataset", "overview", "project", "report",
    paste0("wiz-", vapply(analysis_registry(), function(a) a@id, character(1))))
}
