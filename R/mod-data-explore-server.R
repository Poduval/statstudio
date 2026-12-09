# ==== Project data page, Explore tab: server ====
# Chooses the chart from the variable types and reuses the analyses' engines
# and plots, so nothing is computed here.

# Scatter plots of more rows than this draw a random sample (counts and
# histograms stay exact: they cost little).
.explore_max_rows <- 50000L

# One variable: histogram or bar chart of counts. Two: scatter plot, box plot
# or grouped bar chart. Returns `list(result, plot, note)` (`note` says when a
# scatter plot shows a sample); errors are the engines'.
explore_chart <- function(data, x, y = NULL) {
  if (!length(y) || !nzchar(y) || identical(x, y)) y <- NULL
  numeric <- function(v) detect_type(data[[v]]) == "numeric"
  if (is.null(y) && numeric(x)) {
    if (all(is.na(data[[x]]))) stop("This variable has no values to plot.", call. = FALSE)
    res <- run_descriptives(data, list(vars = x), list(stats = "n"))   # only the plot is used
    return(list(result = res, plot = res@plots[["Histogram"]]))
  }
  roles <- list(x = x)
  note <- NULL
  type <- if (is.null(y)) {
    "bar"
  } else if (numeric(x) && numeric(y)) {
    roles$y <- y
    if (nrow(data) > .explore_max_rows) {
      note <- sprintf("The scatter plot shows a random sample of %s of %s rows.",
                      format(.explore_max_rows, big.mark = ","), format(nrow(data), big.mark = ","))
      data <- data[with_seed(1L, sample.int(nrow(data), .explore_max_rows)), , drop = FALSE]
    }
    "scatter"
  } else if (numeric(x) || numeric(y)) {
    roles$y <- y
    "box"
  } else {
    roles$group <- y
    "bar"
  }
  res <- run_visualisation(data, roles, list(type = type, stat = "count"))
  list(result = res, plot = res@plots[[1L]], note = note)
}

#' Server of the data explore module.
#'
#' @param id Module id.
#' @param state The shared `studio_state()`.
#' @return Called for its side effects.
#' @noRd
mod_data_explore_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns
    # keep the choice when the data changes, as long as the column still exists
    picker <- function(input_id, label, optional) {
      d <- state$data()
      labels <- vapply(names(d), function(nm) paste0(nm, "  \u00b7  ", detect_type(d[[nm]])), character(1))
      choices <- stats::setNames(names(d), labels)
      if (optional) choices <- c("(none)" = "", choices)
      now <- isolate(input[[input_id]])
      selectInput(ns(input_id), label, choices = choices, selectize = FALSE,
                  selected = if (length(now) && now %in% choices) now else choices[[1L]])
    }
    output$x_ui <- renderUI(picker("x", "Variable", FALSE))
    output$y_ui <- renderUI(picker("y", "Compare with (optional)", TRUE))

    chart_now <- reactive({
      d <- state$data()
      req(input$x %in% names(d))
      y <- input$y %||% ""
      tryCatch(explore_chart(d, input$x, if (y %in% names(d)) y), error = function(e) conditionMessage(e))
    })
    # Updating off (`state$auto()`): the chart is drawn when "Draw chart" is
    # pressed, and stays until then.
    drawn <- reactiveVal(NULL)
    observeEvent(input$draw, drawn(list(x = input$x, y = input$y %||% "", chart = isolate(chart_now()))))
    observeEvent(state$rv$reset, drawn(NULL), ignoreInit = TRUE)
    output$draw_ui <- renderUI({
      req(!state$auto())
      actionButton(ns("draw"), "Draw chart", class = "btn btn-primary")
    })
    chart <- reactive({
      if (state$auto()) return(chart_now())
      d <- drawn()
      req(d)
      d$chart
    })
    output$message <- renderUI({
      if (!state$auto()) {
        d <- drawn()
        if (is.null(d)) return(div(class = "callout callout-info", studio_icon("info", 18),
                                   p("Updating is manual. Pick the variables and press Draw chart.")))
        if (!identical(c(d$x, d$y), c(input$x, input$y %||% ""))) {
          return(div(class = "callout callout-info", studio_icon("info", 18),
                     p("The variables changed. Press Draw chart to update the chart below.")))
        }
      }
      ch <- chart()
      if (is.character(ch)) return(div(class = "callout callout-warn", studio_icon("alert", 18), p(ch)))
      lapply(c(ch$note, ch$result@notes), function(n) p(class = "muted", n))
    })
    output$plot <- renderPlot({
      c <- chart()
      req(is.list(c))
      c$plot(c$result, list())
    }, res = 96)
  })
}
