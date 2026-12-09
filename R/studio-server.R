# ==== App shell: server and router ====

#' Top-level server: creates the state, the router and every module.
#'
#' @param input,output,session Shiny server arguments.
#' @return Called for its side effects.
#' @noRd
studio_server <- function(input, output, session) {
  state <- studio_state()

  mod_landing_server("landing", state)
  mod_newproject_server("new", state)
  mod_datasets_server("datasets", state)
  mod_dataset_server("dataset", state)
  mod_data_overview_server("overview", state)
  mod_picker_server("picker", state)
  mod_project_server("project", state)
  mod_report_server("report", state)
  # lapply (not a for loop) so each module captures its own analysis
  lapply(analysis_registry(), function(a) mod_wizard_server(paste0("wiz_", a@id), a, state))

  output$project_bar_name <- renderText(if (state$has_data()) state$project()@name else "")

  output$dataset_chip <- renderUI({
    if (!state$has_data()) return(NULL)
    d <- state$data()
    tags$button(type = "button", class = "dataset-chip", `data-set-input` = "studio_nav",
                `data-value` = "project", title = "The project you are working on",
                span(class = "dataset-label", "Project"),
                span(class = "dataset-name", state$project()@name),
                span(class = "dataset-dim", sprintf("%d \u00d7 %d", nrow(d), ncol(d))))
  })

  # Autosave the open project into the workspace (the dashboard on the
  # landing page lists it), shortly after the last edit.
  autosave <- debounce(reactive(list(project = state$project(), id = state$rv$project_id)), 1500)
  observeEvent(autosave(), {
    x <- autosave()
    req(x$project, x$id)
    # nothing new since the last save (or since it was opened from the workspace)
    req(!(identical(x$id, state$saved$id) && identical(x$project, state$saved$project)))
    tryCatch({
      if (!is.null(workspace_save(x$project, x$id))) {
        state$saved$project <- x$project
        state$saved$id <- x$id
        state$workspace_changed()
      }
    }, error = function(e) {
      studio_toast(session, paste("Could not autosave the project:", conditionMessage(e)), "warn")
    })
  })

  # Browser side: the URL hash follows the view (history, back/forward, reload;
  # www/js/studio.js). The client remembers the id of the open project and, after
  # a reload on one of its pages, asks to get it back. The id is only used
  # through workspace_load(), which accepts safe ids of saved projects.
  observeEvent(state$rv$project_id, ignoreNULL = TRUE,
    session$sendCustomMessage("studio:project", list(id = state$rv$project_id)))
  observeEvent(input$studio_resume, {
    req(!state$has_data())
    id <- as.character(input$studio_resume$id)[1L]
    view <- as.character(input$studio_resume$view)[1L]
    req(valid_project_id(id))
    view <- if (isTRUE(view %in% c("overview", "report"))) view else "project"
    open_workspace_project(session, state, id, view = view, quiet = TRUE)
  })

  # router: the client asks, the server decides (guards against missing data)
  observeEvent(input$studio_nav, {
    view <- input$studio_nav
    if (!view %in% studio_views()) return()
    # a detail page needs a chosen data set; without one show the library
    if (view == "dataset" && is.null(state$rv$dataset)) view <- "datasets"
    if (!view %in% c("landing", "new", "datasets", "dataset") && !state$has_data()) {
      studio_toast(session, "Start a project first: create a new one or open one from the list.", "warn")
      view <- "landing"
    }
    if (state$has_data() && (view == "project" || startsWith(view, "wiz-"))) {
      state$ensure_chapter()
    }
    # an analysis opened from outside the wizards always starts clean
    if (startsWith(view, "wiz-") && !startsWith(state$rv$view, "wiz-")) state$bump_reset()
    state$go(view)
  })
  observeEvent(state$rv$view, session$sendCustomMessage("studio:view", list(view = state$rv$view)))
  observeEvent(state$rv$reset, {
    session$sendCustomMessage("studio:reset", list())
  }, ignoreInit = TRUE)
}
