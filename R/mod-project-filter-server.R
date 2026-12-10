# ==== Project workspace: chapter filter (server part) ====
# The filter chips and the "add condition" form of the active chapter.

# Operators offered for a column type, as c(label = op).
filter_op_choices <- function(type) {
  miss <- c("is missing" = "is_na", "is not missing" = "not_na")
  if (type == "numeric") {
    c("=" = "==", "\u2260" = "!=", "<" = "<", "\u2264" = "<=", ">" = ">", "\u2265" = ">=", missing)
  } else {
    c("is" = "==", "is not" = "!=", "is one of" = "in", "is not one of" = "not_in", miss)
  }
}

#' Server part of the project page: the active chapter's row filter.
#'
#' Called inside `mod_project_server()`, so `input`, `output` and `session`
#' are the module's own.
#' @param input,output,session The module's Shiny objects.
#' @param state The shared `studio_state()`.
#' @param chapter Reactive: the active `Chapter`.
#' @param edit_chapter `function(fn)` applying `fn(project, chapter_id)` to the project.
#' @return Called for its side effects.
#' @noRd
project_filter_server <- function(input, output, session, state, chapter, edit_chapter) {
  ns <- session$ns
  output$row_count <- renderText({
    cd <- state$chapter_data()
    if (length(cd$problems)) return("")
    sprintf("%s of %s rows", format(cd$n_kept, big.mark = ","), format(cd$n_total, big.mark = ","))
  })
  output$filter_chips <- renderUI({
    ch <- chapter()
    cd <- state$chapter_data()
    conds <- ch@filter@conditions
    tagList(
      if (!length(conds)) p(class = "muted", "No filter: all rows are used."),
      if (length(conds)) div(class = "filter-chips",
        lapply(seq_along(conds), function(i) {
          span(class = "fchip", describe_filter(RowFilter(list(conds[[i]]))),
               tags$button(type = "button", `aria-label` = "Remove filter", `data-set-input` = ns("filter_remove"),
                           `data-value` = i, HTML("&times;")))
        })),
      if (length(cd$problems)) div(class = "callout callout-warn", studio_icon("alert", 18),
                                   p(paste(cd$problems, collapse = " "))),
      if (!length(cd$problems) && cd$n_kept == 0L) {
        div(class = "callout callout-warn", studio_icon("alert", 18), p("No rows match this filter."))
      })
  })
  output$f_col_ui <- renderUI({
    d <- state$data()
    labels <- vapply(names(d), function(nm) paste0(nm, "  \u00b7  ", detect_type(d[[nm]])), character(1))
    selectInput(ns("f_col"), "Variable", choices = stats::setNames(names(d), labels), selectize = FALSE)
  })
  output$f_op_ui <- renderUI({
    col <- input$f_col
    req(col %in% names(state$data()))
    selectInput(ns("f_op"), "Condition", choices = filter_op_choices(detect_type(state$data()[[col]])),
                selectize = FALSE)
  })
  output$f_val_ui <- renderUI({
    col <- input$f_col
    op <- input$f_op
    req(col %in% names(state$data()), op)
    if (op %in% .filter_ops_no_value) return(NULL)
    x <- state$data()[[col]]
    if (detect_type(x) == "numeric") {
      numericInput(ns("f_val"), "Value", value = NA)
    } else {
      multi <- op %in% c("in", "not_in")
      selectInput(ns("f_val"), if (multi) "Values" else "Value", choices = levels(x),
                  multiple = multi, selectize = FALSE, size = if (multi) min(6L, nlevels(x)))
    }
  })
  observeEvent(input$f_add, {
    col <- input$f_col
    op <- input$f_op
    req(col, op)
    val <- if (op %in% .filter_ops_no_value) NULL else input$f_val
    cond <- FilterCondition(col, op, val)
    problems <- filter_problems(RowFilter(list(cond)), state$data())
    if (length(problems)) {
      studio_toast(session, problems[[1L]], "warn")
      return()
    }
    f <- chapter()@filter
    f@conditions <- c(f@conditions, list(cond))
    edit_chapter(function(p, cid) project_set_chapter(p, cid, filter = f))
  })
  observeEvent(input$filter_remove, {
    i <- suppressWarnings(as.integer(input$filter_remove))
    f <- chapter()@filter
    req(!is.na(i), i >= 1L, i <= length(f@conditions))
    f@conditions <- f@conditions[-i]
    edit_chapter(function(p, cid) project_set_chapter(p, cid, filter = f))
  })
  observeEvent(input$f_combine, {
    f <- chapter()@filter
    if (!identical(f@combine, input$f_combine)) {
      f@combine <- input$f_combine
      edit_chapter(function(p, cid) project_set_chapter(p, cid, filter = f))
    }
  })
  observeEvent(state$active(), {
    updateRadioButtons(session, "f_combine", selected = isolate(chapter()@filter@combine))
  })
}
