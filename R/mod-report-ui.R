# ==== Report preview: UI ====
# The report as it will be exported, with edit controls on the user's own text
# (see mod-report-server.R). The paper is styled by the report's own CSS.

#' UI of the report module.
#'
#' @param id Module id.
#' @return A `tagList`.
#' @noRd
mod_report_ui <- function(id) {
  ns <- NS(id)
  dl <- function(what, label) downloadLink(ns(paste0("dl_", what)), label = label)
  div(class = "page report-page",
    tags$style(HTML(.report_css)),
    div(class = "page-head",
      div(h1("Report preview",
             help_tip(c("Report (HTML) is one file you can open anywhere or print to PDF.",
                        "Quarto, R Markdown and Markdown give editable text with the figures in a folder, to continue writing in RStudio or elsewhere. All of them contain your titles, notes, tables and methods text."),
                      title = "What can I export?")),
          p(class = "muted", "This is what you will export. Your titles and notes can be edited; results come from R and are locked.")),
      div(class = "page-head-actions",
        tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = "studio_nav",
                    `data-value` = "project", studio_icon("left", 16), "Back to analyses"),
        tags$details(class = "move-menu export-menu",
          tags$summary(class = "btn btn-primary", studio_icon("download", 16), "Export"),
          div(class = "menu",
            dl("report", "Report (HTML)"),
            dl("qmd", "Quarto (.qmd)"),
            dl("rmd", "R Markdown (.Rmd)"),
            dl("md", "Markdown (.md)"))))),
    uiOutput(ns("paper"), class = "report-paper")
  )
}
