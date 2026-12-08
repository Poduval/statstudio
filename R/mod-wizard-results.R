# ==== Generic wizard: preview of the results ====
# Pure UI + output registration for an `AnalysisResult`; called by
# mod_wizard_server().

#' Register plot renderers and CSV/PNG download handlers for one result.
#' @param output The module's `output`.
#' @param analysis The `Analysis` being shown.
#' @param res The `AnalysisResult`.
#' @param popts Function (or reactive) returning the plot options list.
#' @param prefix Prepended to every output id, so several results can live in
#'   one module (the project view shows one per item).
#' @noRd
wizard_register_outputs <- function(output, analysis, res, popts, prefix = "") {
  for (i in seq_along(res@plots)) local({
    i <- i; fn <- res@plots[[i]]; nm <- names(res@plots)[i]
    output[[paste0(prefix, "plot_", i)]] <- renderPlot({
      tryCatch(fn(res, popts()), error = function(e) plot_message(conditionMessage(e)))
    }, res = 110, bg = "white")
    output[[paste0(prefix, "dl_plot_", i)]] <- downloadHandler(
      filename = function() paste0(analysis@id, "-", slugify(nm), ".png"),
      content = function(file) {
        grDevices::png(file, width = 1800, height = 1200, res = 200, bg = "white")
        on.exit(grDevices::dev.off(), add = TRUE)
        fn(res, popts())
      })
  })
  for (i in seq_along(res@tables)) local({
    i <- i; nm <- names(res@tables)[i]; tab <- res@tables[[i]]
    output[[paste0(prefix, "dl_table_", i)]] <- downloadHandler(
      filename = function() paste0(analysis@id, "-", slugify(nm), ".csv"),
      content = function(file) utils::write.csv(tab, file, row.names = FALSE))
  })
}

#' Preview UI for a run state (`idle`, `error` or `ok`).
#' @param st List with `status` plus `result` or `message`.
#' @param ns Module namespace function.
#' @noRd
wizard_results_ui <- function(st, ns) {
  if (st$status == "idle") {
    return(empty_state("chart", "Nothing to show yet", "Assign the variables, then press Preview."))
  }
  if (st$status == "error") {
    return(div(class = "callout callout-error", role = "alert", studio_icon("alert", 18),
               div(strong("The analysis could not be run."), p(st$message))))
  }
  div(class = "results",
    div(class = "results-head", h2("Results"),
        div(class = "results-actions",
            tags$button(type = "button", class = "btn btn-secondary", `data-open-details` = ns("plot_options"),
                        "Plot options"))),
    result_body_ui(st$result, ns))
}

#' Tabset showing one `AnalysisResult`: summary, tables and plots.
#' @param res The `AnalysisResult`.
#' @param ns Namespace function of the module that registered the outputs.
#' @param prefix Same prefix given to `wizard_register_outputs()`.
#' @param hide Part keys to leave out (see `result_parts()`); plots left out
#'   lose their tab, but keep their output ids.
#' @noRd
result_body_ui <- function(res, ns, prefix = "", hide = character()) {
  shown <- result_shown(res, hide)
  has <- function(key) key %in% shown
  plot_idx <- which(paste0("plot:", seq_along(res@plots), ":", names(res@plots)) %in% shown)
  table_idx <- which(paste0("table:", seq_along(res@tables), ":", names(res@tables)) %in% shown)
  text_parts <- has("summary") || has("notes") || has("methods") || length(table_idx)
  tab_ids <- c(if (text_parts) "Summary", names(res@plots)[plot_idx])
  if (!length(tab_ids)) {
    return(div(class = "callout callout-info", studio_icon("info", 18),
               p("Every part of this result is hidden. Edit the analysis to include some.")))
  }
  first_plot_tab <- if (text_parts) 1L else 0L
  div(class = "tabset", `data-key` = if (nzchar(prefix)) prefix,
    div(class = "tab-bar", role = "tablist",
        lapply(seq_along(tab_ids), function(i) {
          tags$button(type = "button", role = "tab", class = if (i == 1) "tab-btn is-active" else "tab-btn",
                      `data-tab` = i, tab_ids[i])
        })),
    if (text_parts) div(class = "tab-panel is-active", `data-tab` = "1",
      if (has("summary")) div(class = "callout callout-info", studio_icon("info", 18), p(res@summary)),
      if (has("notes")) lapply(res@notes, function(n) div(class = "callout callout-warn", studio_icon("alert", 18), p(n))),
      if (has("methods") && length(res@methods)) tags$details(class = "methods-text",
        tags$summary("Methods text (to copy into your report)"),
        p(class = "muted", "Written from what was actually run (test, options, sample size, significance level). The exported report collects it in its methods section."),
        p(paste(res@methods, collapse = " "))),
      lapply(table_idx, function(i) {
        studio_card(
          div(class = "table-head", h3(names(res@tables)[i]),
              downloadLink(ns(paste0(prefix, "dl_table_", i)), label = tagList(studio_icon("download", 14), "CSV"),
                           class = "btn-link")),
          results_table(res@tables[[i]]), class = "table-card")
      })),
    lapply(seq_along(plot_idx), function(j) {
      i <- plot_idx[[j]]
      div(class = if (!text_parts && j == 1L) "tab-panel is-active" else "tab-panel",
        `data-tab` = j + first_plot_tab,
        div(class = "plot-card",
            div(class = "plot-head", h3(names(res@plots)[i]),
                downloadLink(ns(paste0(prefix, "dl_plot_", i)), label = tagList(studio_icon("download", 14), "PNG"),
                             class = "btn-link")),
            plotOutput(ns(paste0(prefix, "plot_", i)), height = "460px")))
    }))
}

#' "Include in the project" checklist for a result (wizard preview).
#'
#' Each box is a `data-set-input` toggle sent to `ns("include_toggle")`, so the
#' server (not the browser) owns the state and nothing races a redraw.
#' @param res The `AnalysisResult`.
#' @param ns Namespace function.
#' @param hide Keys currently left out.
#' @noRd
include_ui <- function(res, ns, hide = character()) {
  parts <- result_parts(res)
  box <- function(key, label) tags$label(class = "include-opt",
    tags$input(type = "checkbox", checked = if (!key %in% hide) NA,
               `data-set-input` = ns("include_toggle"), `data-value` = key),
    span(label))
  studio_card(class = "include-card",
    h3("Include in the project and report"),
    p(class = "muted", "Untick what you do not need. Hidden parts are left out of the project page and every export; the data is not touched."),
    lapply(unique(parts$group), function(g) {
      rows <- parts[parts$group == g, , drop = FALSE]
      div(class = "include-group", span(class = "include-label", g),
          Map(box, rows$key, rows$label))
    }))
}
