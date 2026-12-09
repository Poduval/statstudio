# ==== Landing page: UI ====
# Home: how the app works (a process diagram), the projects (left) and what the
# app can do (right, a filterable gallery). Every project starts here ("New
# project" -> name + data), and every export (report, R code, data, project
# folder) is made from a project's row on this page.

#' The "how it works" steps of the process diagram on the landing page.
#'
#' @return List of step definitions: icon, label, short caption.
#' @noRd
landing_steps <- function() {
  list(
    list("plus", "New project", "Name it"),
    list("upload", "Add data", "Upload CSV or pick a sample"),
    list("filter", "Prepare", "Add columns, filter rows"),
    list("chart", "Analyse", "Drag variables, read results"),
    list("download", "Export", "Report and R code")
  )
}

#' The non-analysis features shown in the gallery (category "project").
#'
#' @return List of feature definitions: icon, title, description.
#' @noRd
landing_features <- function() {
  list(
    list("table", "Data overview and preparation", "Profile columns, fix types, add columns, bins and filters."),
    list("folder", "Chapters", "Group analyses, add notes, filter rows per chapter."),
    list("download", "Reports and R code", "HTML report, Quarto, R Markdown and a base-R script."),
    list("save", "Saved automatically", "Every project stays on this computer. Continue anytime.")
  )
}

#' The gallery filters: all, the analysis goals, and the project features.
#'
#' @return Named character vector: filter id -> label.
#' @noRd
landing_filters <- function() {
  cats <- analysis_categories()
  c(all = "All", vapply(cats, function(x) x$label, character(1)), project = "Project")
}

# A heading in the style of the landing sections: title, quiet subtitle, rule.
landing_title <- function(title, sub = NULL) {
  div(class = "section-title", span(class = "section-title-text", title),
      if (!is.null(sub)) span(class = "section-title-sub", sub))
}

# The process diagram: nodes joined by arrows, no paragraphs.
landing_flow <- function() {
  steps <- landing_steps()
  tags$ol(class = "flow", `aria-label` = "How it works",
    lapply(seq_along(steps), function(i) {
      s <- steps[[i]]
      tags$li(class = if (i == 1L) "on",
        div(class = "node", studio_icon(s[[1]], 30)), h3(s[[2]]), p(s[[3]]))
    }))
}

# One gallery card: analyses start a project when clicked; project features
# are information only. `cats` are the filter ids the card belongs to.
landing_card <- function(icon, title, text, cats, tags_label, action = FALSE) {
  inner <- tagList(
    div(class = "cap-icon", studio_icon(icon, 20)),
    div(h3(title), p(text), div(class = "cap-tags", lapply(tags_label, function(l) span(class = "cap-tag", l)))))
  attrs <- list(class = paste("cap", if (action) "is-action"), `data-cat` = paste(cats, collapse = " "))
  if (action) {
    do.call(tags$button, c(list(type = "button", `data-set-input` = "studio_nav", `data-value` = "new"),
                           attrs, list(inner)))
  } else do.call(div, c(attrs, list(inner)))
}

# The gallery: filter chips and a scrolling grid, two cards per row.
landing_gallery <- function() {
  cats <- analysis_categories()
  filters <- landing_filters()
  cards <- c(
    lapply(analysis_registry(), function(a) {
      landing_card(a@icon, a@title, a@description, a@categories,
                   vapply(a@categories, function(id) cats[[id]]$label, character(1)), action = TRUE)
    }),
    lapply(landing_features(), function(f) landing_card(f[[1]], f[[2]], f[[3]], "project", "Project")))
  tags$section(class = "gallery", `aria-label` = "What you can do",
    div(class = "gallery-head",
      landing_title("What you can do", "click a card to start"),
      div(class = "chips", role = "group", `aria-label` = "Filter by goal",
        lapply(names(filters), function(id) {
          n <- if (id == "all") length(cards) else
            sum(vapply(cards, function(cd) grepl(paste0("(^| )", id, "( |$)"), cd$attribs$`data-cat`), logical(1)))
          tags$button(type = "button", class = paste("chip", if (id == "all") "is-on"),
                      `data-filter` = id, `aria-pressed` = if (id == "all") "true" else "false",
                      filters[[id]], span(class = "chip-n", n))
        }))),
    div(class = "gallery-scroll", tabindex = "0", div(class = "cap-grid", cards),
        p(class = "muted no-match gallery-empty", hidden = NA, "Nothing in this group.")))
}

#' UI of the landing module.
#'
#' @param id Module id.
#' @return A `tagList`.
#' @noRd
mod_landing_ui <- function(id) {
  ns <- NS(id)
  div(class = "page landing",
    div(class = "how",
      landing_title("How it works", "five steps from data to report"),
      div(class = "flow-band", landing_flow())),
    div(class = "landing-split",
      tags$aside(class = "rail",
        landing_title("Analyse your data in minutes", "no code, runs on your machine"),
        div(class = "rail-actions",
          tags$button(type = "button", class = "btn btn-primary btn-lg", `data-set-input` = "studio_nav",
                      `data-value` = "new", studio_icon("plus", 18), "New project"),
          tags$button(type = "button", class = "btn btn-secondary btn-lg", `data-set-input` = "studio_nav",
                      `data-value` = "datasets", "Browse data")),
        div(class = "projects",
          conditionalPanel("output.has_projects", ns = ns,
            div(class = "projects-head",
              h2("Your projects",
                 help_tip(c("Every project is saved automatically on this computer; you can close the app and continue later.",
                            "The three dots on a project offer the whole project as a folder (R code, prepared data and report) or as single files: the report, Quarto, R Markdown, Markdown, the data as CSV, or the project file (.ssproj) to open on another computer."),
                          title = "Saving and exporting"))),
            textInput(ns("query"), NULL, placeholder = "Search projects", width = "100%")),
          uiOutput(ns("projects"), class = "projects-dash"),
          div(class = "dropzone dropzone-compact", tabindex = "0", role = "button",
              title = paste("Saved in", workspace_dir(create = FALSE) %||% ""),
              `aria-label` = "Open a saved project file",
              studio_icon("folder", 18),
              span("Open a project file (.ssproj)"),
              div(class = "dropzone-input",
                  fileInput(ns("project_file"), NULL, multiple = FALSE, accept = ".ssproj")))),
        uiOutput(ns("stats"))),
      landing_gallery()))
}

# The three-dot menu of one project: exports, duplicate and delete; `ns` makes
# the output ids. `can_delete` is FALSE for the open project.
landing_project_menu <- function(ns, pid, name, can_delete = TRUE) {
  dl <- function(what, label, icon = "download") {
    downloadLink(ns(paste0(what, "_", pid)), label = tagList(studio_icon(icon, 16), label))
  }
  act <- function(input, label, icon, ..., class = NULL) {
    tags$button(type = "button", class = class, `data-set-input` = ns(input), `data-value` = pid, ...,
                studio_icon(icon, 16), label)
  }
  tags$details(class = "move-menu proj-menu",
    tags$summary(class = "kebab", title = "Project options", `aria-label` = sprintf("Options for %s", name),
                 studio_icon("more", 18)),
    div(class = "menu", role = "menu",
      div(class = "menu-label", "Export"),
      dl("folder", "Project folder (R code, data, report)", "folder"),
      dl("report", "Report (HTML)"),
      dl("qmd", "Quarto (.qmd)"),
      dl("rmd", "R Markdown (.Rmd)"),
      dl("md", "Markdown (.md)"),
      act("view_code", "View R code", "summary"),
      dl("data", "Data (CSV)", "table"),
      dl("file", "Project file (.ssproj)", "save"),
      tags$hr(),
      act("duplicate_project", "Duplicate project", "copy"),
      if (can_delete) {
        act("delete_project", "Delete project\u2026", "trash", class = "danger",
            `data-confirm` = sprintf("Delete \"%s\" from your projects? This cannot be undone.", name))
      }))
}

#' The empty state shown when there are no saved projects.
#'
#' @return A `tagList`.
#' @noRd
landing_empty <- function() {
  studio_card(class = "empty-projects",
    studio_icon("folder", 28),
    h3("No projects yet"),
    p(class = "muted", "Start with a new project: name it, add your data, and it shows up here."),
    tags$button(type = "button", class = "btn btn-primary", `data-set-input` = "studio_nav",
                `data-value` = "new", studio_icon("plus", 16), "New project"))
}

# "1 chapter", "3 chapters"
count_words <- function(n, one, many = paste0(one, "s")) {
  sprintf("%s %s", format(n, big.mark = ",", trim = TRUE), if (n == 1) one else many)
}

# Short display name of an analysis type; the id itself when it is unknown.
analysis_label <- function(id) {
  for (a in analysis_registry()) if (identical(a@id, id)) return(a@title)
  id
}

# "Name 3" for the most used analysis types, then "+2 more" for the rest, so a
# long list does not stretch the tiles and rows. `counts` is named by id.
analysis_type_labels <- function(counts, max_shown = 3L) {
  counts <- unlist(counts)
  if (!length(counts)) return(character())
  counts <- counts[order(-counts, names(counts))]
  labels <- sprintf("%s %d", vapply(names(counts), analysis_label, character(1)), as.integer(counts))
  extra <- length(labels) - max_shown
  if (extra > 0L) c(labels[seq_len(max_shown)], sprintf("+%d more", extra)) else labels
}

# One quiet line of totals over all projects (from workspace_totals()); the
# analysis types are in its tooltip. Preparation steps and notes are left out:
# they matter inside a project, not on the home page.
landing_stats <- function(totals) {
  num <- function(x) format(x, big.mark = ",", trim = TRUE)
  item <- function(n, one, many = paste0(one, "s"), extra = NULL) {
    span(class = "stat", strong(num(n)), if (n == 1) one else many, extra)
  }
  types <- if (length(totals$by_type)) {
    paste(analysis_type_labels(totals$by_type), collapse = " \u00b7 ")
  } else "No analyses saved yet"
  div(class = "project-stats", role = "group", `aria-label` = "Totals over all projects", title = types,
    item(totals$projects, "project"),
    span(class = "stat", strong(num(totals$rows)), if (totals$rows == 1) "row" else "rows", "of data",
         span(class = "stat-detail", paste0("(", format_bytes(totals$bytes), ")"))),
    item(totals$analyses, "analysis", "analyses"),
    item(totals$chapters, "chapter"))
}

# One row per project (rows of workspace_list()); `current` is the open one.
landing_project_list <- function(d, ns, current = NULL) {
  row <- function(i) {
    r <- d[i, ]
    is_open <- identical(r$id, current)
    tags$li(class = paste("proj", if (is_open) "is-open"),
      div(class = "proj-main",
        div(class = "proj-name", span(class = "name", r$name),
            if (is_open) span(class = "badge-open", "Open now")),
        div(class = "proj-sub",
          paste(r$data_name,
                sprintf("%s \u00d7 %d", format(r$rows, big.mark = ",", trim = TRUE), r$cols),
                format_bytes(r$bytes),
                count_words(r$analyses, "analysis", "analyses"),
                time_ago(r$saved_at), sep = " \u00b7 "))),
      tags$button(type = "button", class = "btn btn-primary btn-sm",
                  `data-set-input` = ns("open_project"), `data-value` = r$id,
                  if (is_open) "Continue" else "Open"),
      landing_project_menu(ns, r$id, r$name, can_delete = !is_open))
  }
  tags$ul(class = "proj-list", lapply(seq_len(nrow(d)), row))
}
