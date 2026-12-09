# ==== Project data page: UI ====
# The data of the open project, in tabs: look (Overview), change (Prepare) and
# chart (Explore). A new data tool is one more entry here.

#' UI of the data overview module.
#'
#' @param id Module id.
#' @return A `tagList`.
#' @noRd
mod_data_overview_ui <- function(id) {
  ns <- NS(id)
  div(class = "page overview",
    div(class = "page-head",
      div(h1(textOutput(ns("title"), inline = TRUE)),
          p(class = "muted", "Check, prepare and explore the data of this project.")),
      tags$button(type = "button", class = "btn btn-primary", `data-set-input` = "studio_nav",
                  `data-value` = "project", "Go to analyses", studio_icon("right", 18))),
    div(class = "tabset",
      div(class = "tab-bar", role = "tablist",
        data_tab_button("overview", "Overview", active = TRUE),
        data_tab_button("prepare", "Prepare"),
        data_tab_button("explore", "Explore")),
      div(class = "tab-panel is-active", `data-tab` = "overview",
        uiOutput(ns("kpis"), class = "kpi-row"),
        div(class = "data-split",
          studio_card(class = "columns-card",
            title = tagList("Columns",
              help_tip(c("Detected type, missing values and a quick look at each variable.",
                         "Click a column to see its details on the right, where you can also change its type."),
                       title = "Columns")),
            uiOutput(ns("profile"))),
          uiOutput(ns("detail"), class = "detail-pane")),
        tags$details(class = "card preview-details",
          tags$summary("Preview the first rows"),
          div(class = "card-body", uiOutput(ns("preview"))))),
      div(class = "tab-panel", `data-tab` = "prepare",
        mod_data_prep_ui(ns("prep")),
        studio_card(title = "Result", p(class = "muted", textOutput(ns("prepared_size"), inline = TRUE)),
                    uiOutput(ns("prepared")))),
      div(class = "tab-panel", `data-tab` = "explore",
        mod_data_explore_ui(ns("explore"))))
  )
}

#' Button that switches a tab of the Data page.
#'
#' @param tab Tab id.
#' @param label Text shown.
#' @param active Whether it is the open tab.
#' @return An HTML tag.
#' @noRd
data_tab_button <- function(tab, label, active = FALSE) {
  tags$button(type = "button", role = "tab", class = if (active) "tab-btn is-active" else "tab-btn",
              `data-tab` = tab, label)
}
