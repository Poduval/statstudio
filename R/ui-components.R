# ==== Reusable UI building blocks ====

#' Card container.
#' @noRd
studio_card <- function(..., title = NULL, subtitle = NULL, class = NULL) {
  div(class = paste("card", class),
      if (!is.null(title)) div(class = "card-head", h3(title),
                               if (!is.null(subtitle)) p(class = "muted", subtitle)),
      div(class = "card-body", ...))
}

#' Headline number tile.
#' @noRd
kpi_tile <- function(label, value, hint = NULL, icon = "table") {
  div(class = "kpi",
      div(class = "kpi-icon", studio_icon(icon, 18)),
      div(class = "kpi-text",
          span(class = "kpi-label", label),
          span(class = "kpi-value", value),
          if (!is.null(hint)) span(class = "kpi-hint", hint)))
}

#' Small (i) button that opens a short explanation next to where it is needed.
#'
#' Uses the browser's popover (top layer, closes on Esc or an outside click;
#' placement in www/js/help.js). Use it for a sentence or two; the long
#' per-analysis texts stay in the info dialog (`analysis_info_dialog()`).
#' @param text Character vector (one paragraph each) or tags.
#' @param title Optional bold first line; also names the button for screen readers.
#' @param id Element id of the popover. Derived from the text when `NULL`, so
#'   the same tip rendered twice shares one id; pass one if two different
#'   tips could collide.
#' @return A `tagList` with the button and the popover.
#' @noRd
help_tip <- function(text, title = NULL, id = NULL) {
  paras <- if (is.character(text)) lapply(text, function(t) span(class = "help-pop-p", t)) else list(text)
  id <- id %||% tip_id(c(title, as.character(text)))
  tagList(
    tags$button(type = "button", class = "help-tip", popovertarget = id,
                `aria-label` = paste0("More information", if (!is.null(title)) paste0(": ", title)),
                studio_icon("info", 15)),
    # spans, so the tip is valid inside headings and table headers
    tags$span(id = id, class = "help-pop", popover = "auto", role = "note",
              if (!is.null(title)) span(class = "help-pop-title", title), paras))
}

#' Stable element id for a tip: a checksum of its text.
#' @noRd
tip_id <- function(text) {
  u <- utf8ToInt(paste(text, collapse = "\n"))
  sprintf("tip-%08x", as.integer(sum(u * ((seq_along(u) %% 997L) + 1L)) %% 2147483647))
}

#' Draggable variable chip (numeric `#` or categorical `Aa` glyph).
#' @noRd
var_chip <- function(name, type, removable = FALSE) {
  div(class = paste("chip", type), draggable = if (!removable) "true",
      tabindex = "0", role = "button", `data-var` = name, `data-type` = type,
      title = paste0(name, " (", type, ")"),
      span(class = "chip-glyph", if (type == "numeric") "#" else "Aa"),
      span(class = "chip-name", name),
      span(class = "chip-type", type),
      if (removable) tags$button(type = "button", class = "chip-remove",
                                 `aria-label` = paste("Remove", name), HTML("&times;")))
}

#' A drop target for variables.
#' @noRd
role_slot <- function(spec) {
  accepts <- spec@accepts
  hint_txt <- switch(accepts, numeric = "numeric", categorical = "categorical", "any type")
  div(class = "role-slot", tabindex = "0", role = "group",
      `data-role` = spec@name, `data-accepts` = accepts,
      `data-multiple` = tolower(as.character(spec@multiple)),
      `aria-label` = paste(spec@label, "drop zone"),
      div(class = "slot-head",
          span(class = "slot-label", spec@label),
          if (spec@required) span(class = "badge badge-req", "required")
          else span(class = "badge", "optional"),
          span(class = "badge badge-type", hint_txt,
               if (spec@multiple) " \u00b7 several")),
      div(class = "slot-drop",
          span(class = "slot-placeholder", "Drag a variable here or click one, then click here"),
          div(class = "slot-chips")),
      if (nzchar(spec@hint)) p(class = "slot-hint", spec@hint))
}

#' Friendly empty / error placeholder; `action` is an optional button.
#' @noRd
empty_state <- function(icon, title, text = NULL, class = NULL, action = NULL) {
  div(class = paste("empty", class), studio_icon(icon, 34), h3(title),
      if (!is.null(text)) p(text), action)
}

#' Format one cell of a results table.
#' @noRd
fmt_cell <- function(x) {
  if (is.na(x)) return("")
  if (is.numeric(x)) {
    if (x == round(x) && abs(x) < 1e9) format(x, scientific = FALSE, trim = TRUE)
    else format(signif(x, 6), scientific = FALSE, trim = TRUE, drop0trailing = TRUE)
  } else as.character(x)
}

#' Data frame -> styled HTML table (numbers right-aligned, scrollable).
#' @param max_rows Rows displayed; the CSV download keeps all rows.
#' @noRd
results_table <- function(df, max_rows = 100L, class = NULL) {
  shown <- utils::head(df, max_rows)
  num <- vapply(shown, is.numeric, logical(1))
  head <- tags$tr(lapply(seq_along(shown), function(j) {
    tags$th(class = if (num[j]) "num", names(shown)[j])
  }))
  body <- lapply(seq_len(nrow(shown)), function(i) {
    tags$tr(lapply(seq_along(shown), function(j) {
      v <- shown[[j]][i]
      tags$td(class = if (num[j]) "num", if (is.factor(v)) as.character(v) else fmt_cell(v))
    }))
  })
  div(class = paste("table-wrap", class),
      tags$table(class = "data-table", tags$thead(head), tags$tbody(body)),
      if (nrow(df) > max_rows) {
        p(class = "table-note", sprintf("Showing %d of %d rows.", max_rows, nrow(df)))
      })
}

#' Send a toast notification to the browser.
#' @noRd
studio_toast <- function(session, message, type = c("info", "success", "warn", "error")) {
  session$sendCustomMessage("studio:toast", list(message = message, type = match.arg(type)))
}

#' Turn a label into a file-name friendly slug.
#' @noRd
slugify <- function(x) gsub("(^-|-$)", "", gsub("[^a-z0-9]+", "-", tolower(x)))

#' The column profile of a data set: one row per variable.
#' @param p Result of `profile_data()`.
#' @param toggle_input Input id that receives a variable whose type should be
#'   switched; `NULL` shows no switch.
#' @noRd
profile_table <- function(p, toggle_input = NULL, select_input = NULL, selected = NULL) {
  type_tip <- if (!is.null(toggle_input)) help_tip(
    c("Numeric: measured quantities such as height or price (means, correlation, regression).",
      "Categorical: groups or labels such as species or yes/no (frequencies, group comparisons).",
      "A column of codes like 1, 2, 3 is often really a group: choose Treat as categorical. The change applies to every analysis."),
    title = "Numeric or categorical?")
  # compact form: click a row to see it in the detail panel (the type switch lives there)
  if (!is.null(select_input)) {
    most <- max(1, p$missing)
    rows <- lapply(seq_len(nrow(p)), function(i) {
      tags$tr(class = paste("pick-row", if (identical(p$name[i], selected)) "is-selected"),
        tabindex = "0", role = "button", `aria-label` = paste("Show details of", p$name[i]),
        `aria-pressed` = if (identical(p$name[i], selected)) "true" else "false",
        `data-set-input` = select_input, `data-value` = p$name[i],
        tags$td(var_chip(p$name[i], p$type[i])),
        tags$td(span(class = paste("type-pill", p$type[i]), p$type[i])),
        tags$td(class = "summary-cell", p$summary[i]),
        tags$td(class = "missing-cell", title = sprintf("%d missing", p$missing[i]),
                span(class = "miss-bar", span(style = sprintf("width:%d%%", round(100 * p$missing[i] / most)))),
                span(class = "num", p$missing[i])))
    })
    return(div(class = "table-wrap",
      tags$table(class = "data-table profile-table profile-compact",
        tags$thead(tags$tr(tags$th("Variable"), tags$th("Type", type_tip), tags$th("Summary"),
                           tags$th("Missing"))),
        tags$tbody(rows))))
  }
  rows <- lapply(seq_len(nrow(p)), function(i) {
    other <- if (p$type[i] == "numeric") "categorical" else "numeric"
    tags$tr(
      tags$td(var_chip(p$name[i], p$type[i])),
      tags$td(span(class = paste("type-pill", p$type[i]), p$type[i])),
      tags$td(class = "num", p$missing[i]),
      tags$td(class = "num", p$unique[i]),
      tags$td(class = "summary-cell", p$summary[i]),
      if (!is.null(toggle_input)) {
        tags$td(tags$button(type = "button", class = "btn-link", `data-set-input` = toggle_input,
                            `data-value` = p$name[i], paste("Treat as", other)))
      })
  })
  div(class = "table-wrap",
      tags$table(class = "data-table profile-table",
        tags$thead(tags$tr(tags$th("Variable"), tags$th("Type", type_tip),
                           tags$th(class = "num", "Missing"),
                           tags$th(class = "num", "Unique"), tags$th("Summary"),
                           if (!is.null(toggle_input)) tags$th(""))),
        tags$tbody(rows)))
}

#' The detail panel of one column on the Data page: type, counts, a small
#' distribution plot (`plot_id`) and the switch between numeric and categorical.
#' @param p One row of `profile_data()`.
#' @param n_rows Number of rows of the data.
#' @param toggle_input Input id that receives the column name to switch its type.
#' @param plot_id Output id of the plot.
#' @noRd
column_detail_ui <- function(p, n_rows, toggle_input, plot_id) {
  other <- if (p$type == "numeric") "categorical" else "numeric"
  stat <- function(label, value) div(class = "detail-stat", span(class = "detail-label", label), strong(value))
  div(class = "card detail-card",
    div(class = "detail-head", h3(p$name), span(class = paste("type-pill", p$type), p$type)),
    div(class = "detail-stats",
      stat("Missing", sprintf("%s (%.1f%%)", format(p$missing, big.mark = ","), 100 * p$missing / max(1, n_rows))),
      stat("Unique values", format(p$unique, big.mark = ","))),
    p(class = "muted detail-summary", p$summary),
    plotOutput(plot_id, height = "150px"),
    tags$button(type = "button", class = "btn btn-secondary btn-sm", `data-set-input` = toggle_input,
                `data-value` = p$name, paste("Treat as", other)))
}

#' Rows, columns, types and missing cells of a data frame as headline tiles.
#' @noRd
data_kpis <- function(d) {
  i <- dataset_info(d)
  tagList(
    kpi_tile("Rows", format(i$rows, big.mark = ","), sprintf("%d complete", i$complete_rows), "table"),
    kpi_tile("Columns", i$cols, NULL, "grid"),
    kpi_tile("Numeric", i$numeric, "measures", "bars"),
    kpi_tile("Categorical", i$categorical, "groups & labels", "summary"),
    kpi_tile("Missing cells", format(i$missing, big.mark = ","),
             sprintf("%.1f%% of all cells", 100 * i$missing / max(1, i$rows * i$cols)), "alert"))
}

# ---- options that only apply sometimes ----
# An option is shown only when it changes the result. These build the JavaScript
# conditions for `conditionalPanel()` inside a wizard.

#' JavaScript for the value of a wizard option.
#' @param opt The id builder given to `Analysis@options_ui`.
#' @param name Option name.
#' @noRd
js_opt <- function(opt, name) sprintf("input['%s']", opt(name))

#' JavaScript for the number of variables in a role slot.
#' @param opt The id builder given to `Analysis@options_ui` (the roles input
#'   sits next to the option inputs).
#' @param role Role name.
#' @noRd
js_n_vars <- function(opt, role) {
  sprintf("[].concat((input['%s'] || {})['%s'] || []).length", sub("opt_$", "roles", opt("")), role)
}
