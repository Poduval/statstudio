# ==== Data overview: server ====

#' Server of the data overview module.
#'
#' @param id Module id.
#' @param state The shared `studio_state()`.
#' @return Called for its side effects.
#' @noRd
mod_data_overview_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    mod_data_prep_server("prep", state)
    mod_data_explore_server("explore", state)
    output$title <- renderText(if (state$has_data()) state$project()@data_name else "Your data")

    output$kpis <- renderUI(data_kpis(state$data()))
    prof <- reactive(profile_data(state$data()))

    # the column shown in the detail panel: the one clicked, else the first
    clicked <- reactiveVal(NULL)
    observeEvent(input$select_col, clicked(input$select_col))
    current_col <- reactive({
      p <- prof()
      if (!is.null(clicked()) && clicked() %in% p$name) clicked() else p$name[[1L]]
    })

    output$profile <- renderUI(profile_table(prof(), session$ns("toggle_type"),
                                             select_input = session$ns("select_col"), selected = current_col()))
    output$detail <- renderUI({
      p <- prof()
      column_detail_ui(p[p$name == current_col(), , drop = FALSE], nrow(state$data()),
                       session$ns("toggle_type"), session$ns("detail_plot"))
    })
    output$detail_plot <- renderPlot(plot_column_overview(state$data()[[current_col()]]), res = 110, bg = "white")
    output$preview <- renderUI(results_table(utils::head(state$data(), 8L), max_rows = 8L))

    # the Prepare tab shows what the steps so far produce
    output$prepared_size <- renderText({
      d <- state$data()
      sprintf("%s rows \u00d7 %d columns after the steps above. First rows:",
              format(nrow(d), big.mark = ","), ncol(d))
    })
    output$prepared <- renderUI(results_table(utils::head(state$data(), 8L), max_rows = 8L))

    observeEvent(input$toggle_type, {
      var <- input$toggle_type
      d <- state$data()
      req(var %in% names(d))
      want <- if (detect_type(d[[var]]) == "numeric") "categorical" else "numeric"
      test <- apply_types(project_prepared(state$project())$data[var], stats::setNames(want, var))
      if (detect_type(test[[var]]) != want) {
        studio_toast(session, sprintf("\"%s\" contains text, so it cannot be treated as numeric.", var), "warn")
        return()
      }
      state$set_override(var, want)
    })
  })
}
