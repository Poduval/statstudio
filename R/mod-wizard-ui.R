# ==== Generic wizard: UI ====
# Drives every analysis from its `Analysis` spec on ONE page: variables,
# options, then a preview with plot options and notes; "Save to project" adds
# it to a chapter. Analyses never touch these files.

#' UI of the wizard module.
#'
#' @param id Module id.
#' @param analysis The `Analysis` object this wizard runs.
#' @return A `tagList`.
#' @noRd
mod_wizard_ui <- function(id, analysis) {
  ns <- NS(id)
  opt <- function(name) ns(paste0("opt_", name))
  popt <- function(name) ns(paste0("popt_", name))
  div(class = "wizard", id = ns("root"), `data-roles-input` = ns("roles"),
    div(class = "wiz-head",
      tags$button(type = "button", class = "btn-link back-link", `data-set-input` = "studio_nav",
                  `data-value` = "project", studio_icon("left", 16), "Analyses"),
      div(class = "analysis-icon small", studio_icon(analysis@icon, 20)),
      div(class = "wiz-title",
          h1(analysis@title, analysis_info_button(analysis, ns("info"))),
          p(class = "muted", analysis@description)),
      picker_open_button("Change analysis", class = "btn-link", icon = "search"),
      analysis_info_dialog(analysis, ns("info"))),
    # Three panes that scroll on their own: variables | build | live result.
    div(class = "wiz-body",
      tags$aside(class = "data-pane",
        div(class = "pane-head", h2("Variables"),
            div(class = "search", studio_icon("search", 16),
                tags$input(type = "search", class = "var-search", placeholder = "Search",
                           `aria-label` = "Search variables"))),
        uiOutput(ns("vars"), class = "chip-list")),
      tags$main(class = "build-pane",
        tags$section(class = "build-section",
          h2("1 \u00b7 Variables",
             help_tip(c("Drag variables from the left into the slots, or click a variable and then a slot.",
                        "Each slot is a role in the analysis, for example the outcome or the groups. It says which variable types it accepts and whether it is required.",
                        "Numeric variables hold numbers; categorical ones hold labels such as groups."),
                      title = "Variable roles", id = ns("roles_tip"))),
          div(class = "slots", lapply(analysis@roles, role_slot)),
          uiOutput(ns("issues"))),
        tags$section(class = "build-section",
          h2("2 \u00b7 Options",
             help_tip("Defaults are sensible. Change only what you need.", title = "Options",
                      id = ns("options_tip"))),
          studio_card(analysis@options_ui(opt)),
          uiOutput(ns("method_help")))),
      tags$section(class = "result-pane",
        h2("3 \u00b7 Result", id = ns("preview_top")),
        uiOutput(ns("stale")),
        plot_options_card(analysis@plot_options_ui(popt), popt),
        uiOutput(ns("results")),
        uiOutput(ns("include")),
        # static, so typing is not interrupted when results redraw; shown
        # only once there are results (wizard.css)
        studio_card(class = "comment-card",
          textAreaInput(ns("comment"), "Your notes", rows = 4, width = "100%",
                        placeholder = "Interpretation, context or conclusions. Saved with this analysis and printed in the report.")))),
    div(class = "wiz-foot",
      uiOutput(ns("save_target"), inline = TRUE, class = "foot-left"),
      tags$button(type = "button", class = "btn btn-secondary", `data-set-input` = "studio_nav",
                  `data-value` = "project", "Cancel"),
      actionButton(ns("preview"), "Preview", class = "btn btn-secondary"),
      actionButton(ns("save"), "Save to project", class = "btn btn-primary")))
}

#' The collapsible "Plot options" card above the results. Static (outside the
#' results output) so its inputs survive redraws; hidden by CSS until there are
#' results. `NULL` when the analysis has no plot input (only a hint text).
#' @param ui What `Analysis@plot_options_ui` returned.
#' @param popt The id builder given to it.
#' @noRd
plot_options_card <- function(ui, popt) {
  if (is.null(ui) || !grepl(popt(""), as.character(ui), fixed = TRUE)) return(NULL)
  tags$details(class = "card plot-options-card", id = sub("popt_$", "plot_options", popt("")),
    tags$summary(studio_icon("chart", 16), span("Plot options"),
                 span(class = "muted", "change how the plots look")),
    div(class = "card-body", ui))
}
