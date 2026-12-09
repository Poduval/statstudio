# ==== App shell: UI ====

.studio_css <- c("tokens", "base", "layout", "components", "wizard", "results", "project", "report", "picker", "dark")
.studio_js <- c("studio", "dnd", "upload", "wizard", "project", "picker", "help", "landing")

#' Top-level page: navigation, every view and the bundled CSS/JS.
#'
#' @return A Shiny UI.
#' @noRd
studio_ui <- function() {
  analyses <- analysis_registry()
  tagList(
    tags$head(
      tags$meta(charset = "utf-8"),
      tags$meta(name = "viewport", content = "width=device-width, initial-scale=1"),
      tags$title("STATS Studio"),
      tags$link(rel = "icon", type = "image/svg+xml", href = "studio/favicon.svg"),
      lapply(.studio_css, function(f) tags$link(rel = "stylesheet", href = sprintf("studio/css/%s.css", f))),
      tags$script(src = "studio/js/theme-init.js")
    ),
    div(class = "studio-root",
      tags$a(class = "skip-link", href = "#main", "Skip to content"),
      # One bar. On app pages it shows Home / Data library; on the pages of the
      # open project it shows the project (with a menu back to Home and the
      # Data library), its numbered steps and the Add analysis button (studio.js
      # sets data-section on .studio-root, layout.css swaps the two).
      tags$header(class = "topbar",
        tags$button(type = "button", class = "brand", `data-set-input` = "studio_nav", `data-value` = "landing",
                    span(class = "brand-mark", studio_icon("logo", 28)), span(class = "brand-name", "STATS Studio")),
        tags$nav(class = "crumbs", `aria-label` = "Sections",
          nav_crumb("landing", "Home"),
          nav_crumb("datasets", "Data library")),
        div(class = "projectnav",
          tags$details(class = "move-menu project-menu",
            tags$summary(class = "project-switch", title = "The project you are working on",
              span(class = "dataset-label", "Project"),
              textOutput("project_bar_name", inline = TRUE),
              studio_icon("down", 14)),
            div(class = "menu",
              tags$button(type = "button", `data-set-input` = "studio_nav", `data-value` = "landing", "All projects (Home)"),
              tags$button(type = "button", `data-set-input` = "studio_nav", `data-value` = "datasets", "Data library"))),
          tags$nav(class = "projectbar-tabs", `aria-label` = "This project",
            nav_crumb("overview", "Data", num = 1L),
            nav_crumb("project", "Analyses", num = 2L),
            nav_crumb("report", "Report", num = 3L))),
        div(class = "topbar-right",
          picker_open_button(class = "btn btn-primary btn-sm topbar-add"),
          uiOutput("dataset_chip", inline = TRUE),
          tags$button(type = "button", class = "icon-btn theme-toggle", `aria-label` = "Toggle dark mode",
                      title = "Toggle light/dark", studio_icon("moon", 18)))),
      tags$main(id = "main",
        div(class = "view is-active", `data-view` = "landing", mod_landing_ui("landing")),
        div(class = "view", `data-view` = "new", mod_newproject_ui("new")),
        div(class = "view", `data-view` = "datasets", mod_datasets_ui("datasets")),
        div(class = "view", `data-view` = "dataset", mod_dataset_ui("dataset")),
        div(class = "view", `data-view` = "overview", mod_data_overview_ui("overview")),
        div(class = "view", `data-view` = "project", mod_project_ui("project")),
        div(class = "view", `data-view` = "report", mod_report_ui("report")),
        lapply(analyses, function(a) {
          div(class = "view view-wizard", `data-view` = paste0("wiz-", a@id), mod_wizard_ui(paste0("wiz_", a@id), a))
        })),
      mod_picker_ui("picker"),
      # shown by studio.js after 0.4 s of waiting for R (slow analyses, big plots)
      div(class = "busy-indicator", role = "status", `aria-live` = "polite",
        span(class = "busy-bar"), span(class = "busy-label")),
      div(class = "toasts", `aria-live` = "polite"),
      lapply(.studio_js, function(f) tags$script(src = sprintf("studio/js/%s.js", f)))
    )
  )
}

# A navigation button; studio.js marks the one for the current view.
# `num` numbers the steps of a project.
nav_crumb <- function(view, label, num = NULL) {
  tags$button(type = "button", class = "crumb", `data-view-btn` = view, `data-set-input` = "studio_nav",
              `data-value` = view, if (!is.null(num)) span(class = "crumb-num", num), span(class = "crumb-label", label))
}
