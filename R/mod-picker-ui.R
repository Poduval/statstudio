# ==== Analysis picker: UI ====
# A modal <dialog> (opened from anywhere in a project by [data-info-open=
# "analysis-picker"], see studio.js) listing every analysis with a search box
# and category chips. Filtering is client side (www/js/picker.js); choosing a
# row sends studio_nav = "wiz-<id>".

.picker_id <- "analysis-picker"

#' The button that opens the picker.
#'
#' @param label Button text.
#' @param class CSS classes.
#' @param icon Icon name for `studio_icon()`, or `NULL`.
#' @return A `shiny.tag`.
#' @noRd
picker_open_button <- function(label = "Add analysis", class = "btn btn-primary", icon = "plus") {
  tags$button(type = "button", class = class, `data-info-open` = .picker_id,
              `aria-haspopup` = "dialog", if (!is.null(icon)) studio_icon(icon, 16), span(class = "btn-label", label))
}

#' One row of the picker: icon, title, description, "use when" and category tags.
#' @noRd
picker_row <- function(a) {
  cats <- analysis_categories()
  mine <- intersect(names(cats), a@categories)
  use_when <- a@info$use_when
  text <- tolower(paste(c(a@title, a@description, a@keywords), collapse = " "))
  tags$button(type = "button", class = "picker-row", `data-set-input` = "studio_nav",
              `data-value` = paste0("wiz-", a@id), `data-cats` = paste(mine, collapse = " "),
              `data-text` = text,
    div(class = "analysis-icon small", studio_icon(a@icon, 20)),
    div(class = "picker-text",
      span(class = "picker-title", a@title),
      span(class = "picker-desc", a@description),
      if (length(use_when)) span(class = "picker-use", tags$strong("Use it when: "), use_when[[1L]]),
      if (length(mine)) span(class = "picker-tags",
        lapply(mine, function(id) span(class = "badge", cats[[id]]$label)))),
    studio_icon("right", 16))
}

#' UI of the picker module: the dialog.
#'
#' @param id Module id.
#' @return A `shiny.tag`.
#' @noRd
mod_picker_ui <- function(id) {
  ns <- NS(id)
  cats <- analysis_categories()
  tags$dialog(class = "info-dialog picker-dialog", id = .picker_id, `aria-label` = "Choose an analysis",
    div(class = "info-head",
      h2("Choose an analysis"),
      tags$button(type = "button", class = "icon-btn", `data-info-close` = "",
                  `aria-label` = "Close", studio_icon("x", 18))),
    div(class = "picker-tools",
      p(class = "muted picker-target", textOutput(ns("target"), inline = TRUE)),
      div(class = "search",
        studio_icon("search", 16),
        tags$input(type = "search", class = "picker-search", placeholder = "Search by name or method, e.g. t-test",
                   `aria-label` = "Search analyses", autocomplete = "off")),
      div(class = "picker-chips", role = "group", `aria-label` = "Filter by goal",
        tags$button(type = "button", class = "chip-filter is-active", `data-picker-cat` = "all",
                    `aria-pressed` = "true", "All"),
        lapply(names(cats), function(id) {
          tags$button(type = "button", class = "chip-filter", `data-picker-cat` = id,
                      `data-hint` = cats[[id]]$hint, `aria-pressed` = "false", cats[[id]]$label)
        })),
      p(class = "muted picker-hint", `aria-hidden` = "true")),
    div(class = "info-body picker-list",
      lapply(analysis_registry(), picker_row),
      div(class = "picker-empty", hidden = NA,
        p("No analysis matches your search."),
        tags$button(type = "button", class = "btn btn-secondary btn-sm picker-clear", "Clear filters"))),
    p(class = "picker-count muted", role = "status", `aria-live` = "polite"))
}
