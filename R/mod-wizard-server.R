# ==== Generic wizard: server ====
# Roles, validation, preview and saving the analysis. Results rendering lives
# in mod-wizard-results.R.

# value of the "Save in" menu that creates a chapter
.new_chapter <- "__new__"

#' Server of the wizard module.
#'
#' @param id Module id.
#' @param analysis The `Analysis` object this wizard runs.
#' @param state The shared `studio_state()`.
#' @return Called for its side effects.
#' @noRd
mod_wizard_server <- function(id, analysis, state) {
  force(analysis)
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    data <- state$data                 # typed data, for the variables pane

    # -- variables pane ------------------------------------------------------
    output$vars <- renderUI({
      if (!state$has_data()) return(empty_state("database", "No data yet", "Load a dataset first."))
      d <- data()
      tagList(lapply(names(d), function(nm) var_chip(nm, detect_type(d[[nm]]))))
    })

    # -- where the analysis would be saved -----------------------------------
    # The chapter chosen next to "Save to project" (default: the active one);
    # "New chapter" analyses all rows. Editing an item keeps its own chapter.
    bound <- reactiveVal(NULL)  # list(chapter =, item =) of the item being edited
    item_exists <- function(p, b) {
      !is.null(b) && !is.null(tryCatch(project_get_item(p, b$chapter, b$item),
                                       error = function(e) NULL))
    }
    editing <- reactive(item_exists(state$rv$project, bound()))
    target <- reactive({
      if (editing()) return(bound()$chapter)
      sel <- input$save_chapter
      if (is.null(sel) || !nzchar(sel)) state$rv$active else sel
    })
    target_data <- reactive({
      p <- state$rv$project
      tg <- target()
      ch <- if (identical(tg, .new_chapter)) Chapter(analysis@title) else
        tryCatch(project_get_chapter(p, tg), error = function(e) NULL)
      req(ch)
      chapter_data(p, ch, base = state$rv$data)
    })
    output$save_target <- renderUI({
      if (editing() || !state$has_data()) return(NULL)
      state$rv$reset
      p <- state$rv$project
      ids <- vapply(p@chapters, function(ch) ch@id, character(1))
      titles <- vapply(p@chapters, function(ch) ch@title, character(1))
      div(class = "save-target",
        selectInput(ns("save_chapter"), "Save in", selected = isolate(state$rv$active),
                    choices = c(stats::setNames(ids, titles), "New chapter" = .new_chapter)))
    })

    # -- roles & validation --------------------------------------------------
    roles <- reactive({
      raw <- input$roles
      out <- lapply(analysis@roles, function(spec) as.character(unlist(raw[[spec@name]])))
      stats::setNames(out, vapply(analysis@roles, function(s) s@name, character(1)))
    })
    issues <- reactive({
      if (!state$has_data()) return("Load a dataset first.")
      cd <- target_data()
      if (length(cd$problems)) {
        return(paste("The chapter filter cannot be applied:", cd$problems))
      }
      if (cd$n_kept == 0L) {
        return("The chapter filter leaves no rows. Change the filter in the project first.")
      }
      validate_roles(analysis, roles(), cd$data)
    })
    output$issues <- renderUI({
      msgs <- issues()
      if (!length(msgs) || is.null(input$roles)) return(NULL)
      div(class = "callout callout-warn", role = "status", studio_icon("alert", 18),
          tags$ul(lapply(msgs, tags$li)))
    })

    # -- options -------------------------------------------------------------
    collect <- function(prefix) {
      all <- reactiveValuesToList(input)
      keep <- all[startsWith(names(all), prefix)]
      stats::setNames(keep, substring(names(keep), nchar(prefix) + 1L))
    }
    popts <- reactive(collect("popt_"))

    # "About this method": follows the selected options. Kept in a reactiveVal
    # so the box (and any opened documentation) only redraws when it changes.
    help_entries <- reactive(analysis@method_help(collect("opt_"), roles()))
    help_shown <- reactiveVal(list())
    observe({
      entries <- help_entries()
      if (!identical(entries, isolate(help_shown()))) help_shown(entries)
    })
    output$method_help <- renderUI(method_help_ui(help_shown()))

    # -- preview and save ----------------------------------------------------
    # Preview resolves a draft item on a local copy of the project, so nothing
    # is stored until "Save to project".
    run_state <- reactiveVal(list(status = "idle"))
    hide_state <- reactiveVal(character())   # result parts left out (Item@hide)
    shown_key <- reactiveVal(NULL)  # what the preview on screen was made from
    current_key <- reactive(hash_object(list(roles(), collect("opt_"), target())))
    output$stale <- renderUI({
      if (run_state()$status == "idle" || identical(shown_key(), current_key())) return(NULL)
      div(class = "callout callout-info", role = "status", studio_icon("info", 18),
          p("The variables or options changed. Press Preview to refresh the results."))
    })

    as_run_state <- function(res) {
      if (res$status == "ok") list(status = "ok", result = res$result)
      else list(status = "error", message = paste(res$problems, collapse = " "))
    }
    # the spec as an item, in a copy of the project (the chapter is added to the
    # copy when the target is "New chapter"); returns the copy and the ids
    draft_project <- function(text = "") {
      p <- state$rv$project
      b <- bound()
      spec <- list(roles = roles(), opts = collect("opt_"), popts = popts(), hide = hide_state())
      if (editing()) {
        p <- do.call(project_update_item, c(list(p, b$chapter, b$item), spec, list(text = text)))
        return(list(project = p, chapter = b$chapter, item = b$item))
      }
      cid <- target()
      if (identical(cid, .new_chapter)) {
        p <- project_add_chapter(p, analysis@title)
        cid <- p@chapters[[length(p@chapters)]]@id
      }
      p <- project_add_item(p, cid, do.call(Item, c(list("analysis", analysis@id), spec, list(text = text))))
      ch <- project_get_chapter(p, cid)
      list(project = p, chapter = cid, item = ch@items[[length(ch@items)]]@id)
    }
    run_preview <- function() {
      if (length(issues())) {
        studio_toast(session, issues()[1], "warn")
        return(FALSE)
      }
      d <- draft_project()
      run_state(as_run_state(resolve_item(d$project, d$chapter, d$item, state$cache, base = state$rv$data)))
      shown_key(current_key())
      TRUE
    }
    observeEvent(input$preview, {
      # bring the preview into view (it sits below the options)
      if (run_preview()) session$sendCustomMessage("studio:scroll-to", list(id = ns("preview_top")))
    })

    observeEvent(input$save, {
      if (run_state()$status != "ok" || !identical(shown_key(), current_key())) {
        if (!run_preview()) return()
      }
      if (run_state()$status != "ok") {
        studio_toast(session, run_state()$message, "warn")
        return()
      }
      d <- draft_project(text = input$comment %||% "")
      state$update(function(old) d$project)
      state$set_active(d$chapter)
      ch <- project_get_chapter(d$project, d$chapter)
      studio_toast(session, sprintf("Saved to \"%s\".", ch@title), "success")
      state$go("project")
    })

    # Opening an existing item (project view -> Edit): refill the variable
    # slots and every option, then show its results.
    send_values <- function(prefix, vals) {
      for (nm in names(vals)) {
        v <- vals[[nm]]
        session$sendInputMessage(paste0(prefix, nm), list(value = if (is.null(v)) character() else v))
      }
    }
    observeEvent(state$rv$edit, {
      e <- state$rv$edit
      req(identical(e$analysis, analysis@id))
      p <- state$rv$project
      item <- tryCatch(project_get_item(p, e$chapter, e$item), error = function(err) NULL)
      req(item)
      bound(list(chapter = e$chapter, item = e$item))
      session$sendCustomMessage("studio:set-roles", list(root = ns("root"), roles = item@roles))
      send_values("opt_", item@opts)
      send_values("popt_", item@popts)
      hide_state(item@hide)
      updateTextAreaInput(session, "comment", value = item@text)
      updateActionButton(session, "save", label = "Update item")
      run_state(as_run_state(resolve_item(p, e$chapter, e$item, state$cache, base = state$rv$data)))
      shown_key(NULL)
    })

    # start clean when the dataset, a type or the entry point changes (JS
    # clears the slots)
    observeEvent(state$rv$reset, {
      run_state(list(status = "idle"))
      hide_state(character())
      shown_key(NULL)
      bound(NULL)
      updateTextAreaInput(session, "comment", value = "")
      updateActionButton(session, "save", label = "Save to project")
    }, ignoreInit = TRUE)

    # -- results (R/mod-wizard-results.R) ------------------------------------
    observeEvent(run_state(), {
      st <- run_state()
      if (st$status == "ok") wizard_register_outputs(output, analysis, st$result, popts)
    })
    output$results <- renderUI(wizard_results_ui(run_state(), session$ns))
    # "Include in the project": the boxes are toggles kept in hide_state; the
    # panel is not redrawn by a toggle (isolate), only by a new result
    output$include <- renderUI({
      st <- run_state()
      req(st$status == "ok")
      include_ui(st$result, session$ns, isolate(hide_state()))
    })
    observeEvent(input$include_toggle, {
      st <- run_state()
      req(st$status == "ok", input$include_toggle %in% result_parts(st$result)$key)
      key <- input$include_toggle
      hide_state(if (key %in% hide_state()) setdiff(hide_state(), key) else union(hide_state(), key))
    })
  })
}
