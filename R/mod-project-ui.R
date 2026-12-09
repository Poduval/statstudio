# ==== Project workspace: UI ====
# Outline of chapters on the left; the active chapter (title, row filter,
# items with their results) on the right.

#' UI of the project module.
#'
#' @param id Module id.
#' @return A `tagList`.
#' @noRd
mod_project_ui <- function(id) {
  ns <- NS(id)
  div(class = "page project",
    div(class = "page-head",
      div(h1("Analyses"),
          p(class = "muted", textOutput(ns("subtitle"), inline = TRUE))),
      div(class = "auto-switch",
        checkboxInput(ns("auto_update"), "Update automatically", value = TRUE),
        help_tip(c("On: results are calculated as you work (the first few at once, the rest as you scroll).",
                   "Off: nothing is recalculated until you press Update results. Changed analyses stay on screen marked as outdated. This suits large data. Projects with more than 200,000 rows start with it off."),
                 title = "Update automatically"))),
    div(class = "project-body",
      tags$aside(class = "outline", `aria-label` = "Chapters",
        div(class = "pane-head", h2("Chapters",
              help_tip(c("A chapter groups analyses that belong together, for example one question or one subset of the data.",
                         "Every analysis in a chapter uses the chapter's rows (its filter). Duplicate a chapter to run the same analyses on another subset. Chapters become the numbered sections of the report."),
                       title = "What is a chapter?")),
            tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("chapter_add"),
                        `data-value` = "1", `aria-label` = "Add chapter", title = "Add chapter",
                        studio_icon("plus", 16))),
        uiOutput(ns("outline"))),
      tags$section(class = "chapter",
        div(class = "chapter-head",
          span(class = "chapter-num", textOutput(ns("chapter_num"), inline = TRUE)),
          uiOutput(ns("chapter_head"), class = "chapter-title"),
          div(class = "chapter-actions",
            picker_open_button(),
            uiOutput(ns("chapter_move"), class = "item-actions", inline = TRUE),
            tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("chapter_dup"),
                        `data-value` = "1", `aria-label` = "Duplicate chapter",
                        title = "Duplicate chapter (to compare another subset)", studio_icon("copy", 16)),
            tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("chapter_del"),
                        `data-value` = "1", `aria-label` = "Delete chapter", title = "Delete chapter",
                        `data-confirm` = "Delete this chapter and everything in it?", studio_icon("trash", 16)))),
        studio_card(class = "filter-card",
          div(class = "filter-head", studio_icon("filter", 16), h3("Rows",
                help_tip(c("Keep only the rows that match, for example age above 30 or group is A. All analyses in this chapter then use just those rows.",
                           "With several filters, choose whether a row must match all of them or any one. Steps from Prepare your data run first, on every chapter."),
                         title = "Row filter")),
              span(class = "muted", textOutput(ns("row_count"), inline = TRUE))),
          uiOutput(ns("filter_chips")),
          tags$details(class = "filter-form",
            tags$summary(studio_icon("plus", 14), "Add filter"),
            div(class = "filter-fields",
              uiOutput(ns("f_col_ui")), uiOutput(ns("f_op_ui")), uiOutput(ns("f_val_ui")),
              actionButton(ns("f_add"), "Add filter", class = "btn btn-secondary")),
            radioButtons(ns("f_combine"), "When there are several filters, keep rows that match",
                         choices = c("all of them" = "and", "any of them" = "or"), inline = TRUE))),
        uiOutput(ns("update_bar")),
        uiOutput(ns("family")),
        uiOutput(ns("items"), class = "items"),
        tags$details(class = "card note-card note-details",
          tags$summary(studio_icon("plus", 14), "Add a note to this chapter"),
          div(class = "card-body",
            textAreaInput(ns("note_text"), NULL, rows = 2, width = "100%",
                          placeholder = "Context, decisions or interpretation to keep with the results"),
            actionButton(ns("note_add"), "Add note", class = "btn btn-secondary")))))
  )
}
