# ==== Analysis picker: server ====

#' Server of the picker module: says which chapter the analysis will join.
#'
#' @param id Module id.
#' @param state The shared `studio_state()`.
#' @return Called for its side effects.
#' @noRd
mod_picker_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    output$target <- renderText({
      req(state$has_data(), state$active())
      ch <- project_get_chapter(state$project(), state$active())
      sprintf("It will be added to chapter \"%s\" (%s).", ch@title, tolower(describe_filter(ch@filter)))
    })
    # the dialog is closed (hidden) most of the time; keep the line ready
    outputOptions(output, "target", suspendWhenHidden = FALSE)
  })
}
