# ==== Project workspace: item cards (UI builders) ====
# HTML of one item, its notes and the small buttons; used by mod-project-items-server.R.

# Small arrow button; `value` is sent to `input_id` (item moves also carry the id).
move_button <- function(input_id, direction, label, disabled = FALSE, value = direction) {
  tags$button(type = "button", class = "icon-btn", `data-set-input` = input_id,
              `data-value` = value, `aria-label` = label, title = label,
              disabled = if (disabled) "disabled", studio_icon(direction, 16))
}

# One item of a chapter: header (title, move, edit, remove) and its result or
# problem. `pos`/`n` disable the arrows at the ends; `editing` swaps a note's
# text for an editor; `other_chapters` fills the "Move to" menu.
item_card <- function(item, res, ns, pos = 1L, n = 1L, editing = FALSE, other_chapters = list(),
                      parts_open = FALSE) {
  is_note <- item@type == "note"
  analysis <- if (!is_note) get_analysis(item@analysis_id)
  title <- if (nzchar(item@title)) item@title else if (is_note) "Note" else
    if (is.null(analysis)) item@analysis_id else analysis@title
  body <- switch(res$status,
    ok = result_body_ui(res$result, ns, prefix = paste0(item@id, "_"), hide = item@hide),
    note = if (editing) note_editor(item, ns) else note_view(item@text),
    incomplete = , filter_error = , empty = , error = div(class = "callout callout-warn", studio_icon("alert", 18),
      div(strong(if (res$status == "error") "This analysis could not be run." else "This item needs attention."),
          tags$ul(lapply(res$problems, tags$li)))))
  div(class = paste("item-card", if (is_note) "is-note"),
    div(class = "item-head",
      div(class = "item-title", if (!is_note && !is.null(analysis)) div(class = "analysis-icon small", studio_icon(analysis@icon, 18)),
          h2(title)),
      div(class = "item-actions",
        move_button(ns("item_move"), "up", "Move up", disabled = pos == 1L,
                    value = paste0(item@id, "|up")),
        move_button(ns("item_move"), "down", "Move down", disabled = pos == n,
                    value = paste0(item@id, "|down")),
        if (length(other_chapters)) {
          tags$details(class = "move-menu",
            tags$summary(class = "btn btn-secondary btn-sm", "Move to\u2026"),
            div(class = "menu", lapply(other_chapters, function(ch) {
              tags$button(type = "button", `data-set-input` = ns("item_to_chapter"),
                          `data-value` = paste0(item@id, "|", ch$id), ch$title)
            })))
        },
        if (is_note && !editing) {
          tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("note_edit"),
                      `data-value` = item@id, "Edit")
        },
        if (!is_note && !is.null(analysis)) {
          tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("item_edit"),
                      `data-value` = item@id, `aria-label` = paste("Edit", title), "Edit")
        },
        tags$button(type = "button", class = "icon-btn", `data-set-input` = ns("item_remove"),
                    `data-value` = item@id, `aria-label` = "Remove item", title = "Remove from chapter",
                    `data-confirm` = "Remove this item from the chapter?", studio_icon("trash", 16)))),
    if (res$status == "ok") item_parts_menu(item, res$result, ns, parts_open),
    body,
    if (!is_note) item_comment(item, ns, editing))
}

# The user's Markdown, as it appears in the report.
note_view <- function(text) div(class = "note-md", HTML(note_html(text)))

#' Editor for the user's Markdown note of an item.
#'
#' @param item An `Item`.
#' @param ns Module namespace function.
#' @param label Optional label above the editor.
#' @return A `tagList`.
#' @noRd
note_editor <- function(item, ns, label = NULL) {
  div(class = "note-editor",
    textInput(ns("note_edit_title"), "Heading (optional)", value = item@title, width = "100%"),
    textAreaInput(ns("note_edit_text"), label, value = item@text, rows = 4, width = "100%"),
    div(class = "item-actions",
      actionButton(ns("note_save"), "Save note", class = "btn btn-primary btn-sm"),
      actionButton(ns("note_cancel"), "Cancel", class = "btn btn-secondary btn-sm")))
}

# The user's notes under an analysis (printed with it in the report).
item_comment <- function(item, ns, editing = FALSE) {
  if (editing) return(note_editor(item, ns, "Your notes on these results"))
  has <- nzchar(trimws(item@text))
  button <- tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = ns("note_edit"),
                        `data-value` = item@id, if (has) "Edit notes" else "Add notes")
  div(class = if (has) "item-comment" else "item-comment is-empty",
    if (has) tagList(h3("Your notes"), note_view(item@text)),
    button)
}

# "Show in report" menu of an analysis card: one box per part of the result.
# Each box sends "<item id>|<part key>" to `item_include`; the menu stays open
# across the redraw that follows (`open`).
item_parts_menu <- function(item, res, ns, open = FALSE) {
  parts <- result_parts(res)
  shown <- result_shown(res, item@hide)
  tags$details(class = "parts-menu", open = if (open) NA,
    tags$summary(class = "btn btn-secondary btn-sm",
                 sprintf("Show in report (%d of %d)", length(shown), nrow(parts))),
    div(class = "parts-list", lapply(seq_len(nrow(parts)), function(i) {
      tags$label(class = "include-opt",
        tags$input(type = "checkbox", checked = if (parts$key[i] %in% shown) NA,
                   `data-set-input` = ns("item_include"),
                   `data-value` = paste0(item@id, "|", parts$key[i])),
        span(parts$label[i]), span(class = "muted", parts$group[i]))
    })))
}
