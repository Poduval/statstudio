# The project page draws every item in its own output (`card_<id>`). This returns
# the HTML of all cards of the active chapter, in order, for assertions.
items_html <- function(output, state) {
  shiny::getDefaultReactiveDomain()$flushReact()   # the cards are filled by an observer
  ch <- project_get_chapter(shiny::isolate(state$project()), shiny::isolate(state$active()))
  paste(vapply(ch@items, function(it) {
    paste(output[[paste0("card_", it@id)]]$html, collapse = "")
  }, character(1)), collapse = "")
}
