# ==== Project workspace: items (server part) ====
# The chapter's results, the multiple-testing card, moving items and notes.

#' Server part of the project page: items, multiple-testing card and notes.
#'
#' Called inside `mod_project_server()`, so `input`, `output` and `session`
#' are the module's own.
#' @inheritParams project_filter_server
#' @return Called for its side effects.
#' @noRd
project_items_server <- function(input, output, session, state, chapter, edit_chapter) {
  ns <- session$ns
  # -- items ---------------------------------------------------------------
  resolved <- reactive({
    ch <- chapter()
    p <- state$project()
    lapply(ch@items, function(it) {
      list(item = it, res = resolve_item(p, ch@id, it@id, state$cache, base = state$data()))
    })
  })

  # Every item has its own card output (`card_<id>`) and its own plot and
  # download outputs (`<id>_plot_<k>`, ...). They are made once and fed from small
  # reactiveVals that change only when that item does, so editing one note, one
  # plot option or one filter redraws only what it affects, and the cards keep
  # their selected tab. Only a change of the list itself (add, remove, move,
  # another chapter) rebuilds every card.
  item_store <- new.env(parent = emptyenv())   # id -> env(card, plot, sig_card, sig_plot, n_plots, n_tables)
  item_ids <- reactiveVal(character())
  sync <- new.env(parent = emptyenv())
  sync$rebuilt <- 0L                           # bumped when the list changes (forces every card to be sent again)

  ensure_item <- function(id) {
    st <- item_store[[id]]
    if (!is.null(st)) return(st)
    st <- new.env(parent = emptyenv())
    st$card <- reactiveVal(NULL)
    st$plot <- reactiveVal(NULL)
    st$sig_card <- NULL
    st$sig_plot <- NULL
    st$n_plots <- 0L
    st$n_tables <- 0L
    item_store[[id]] <- st
    output[[paste0("card_", id)]] <- renderUI({
      s <- st$card()
      req(s)
      item_card(s$item, s$res, ns, pos = s$pos, n = s$n, editing = s$editing, other_chapters = s$others,
                parts_open = s$parts_open)
    })
    st
  }

  # plot and download outputs of one item, as many as its result needs; each reads
  # the item's current result and plot options, so they are never defined twice
  ensure_result_outputs <- function(id, st, res) {
    prefix <- paste0(id, "_")
    for (k in setdiff(seq_along(res@plots), seq_len(st$n_plots))) local({
      k <- k
      output[[paste0(prefix, "plot_", k)]] <- renderPlot({
        s <- st$plot()
        req(s, length(s$res@plots) >= k)
        tryCatch(s$res@plots[[k]](s$res, s$popts), error = function(e) plot_message(conditionMessage(e)))
      }, res = 110, bg = "white")
      output[[paste0(prefix, "dl_plot_", k)]] <- downloadHandler(
        filename = function() {
          s <- st$plot()
          paste0(s$analysis, "-", slugify(names(s$res@plots)[k]), ".png")
        },
        content = function(file) {
          s <- st$plot()
          grDevices::png(file, width = 1800, height = 1200, res = 200, bg = "white")
          on.exit(grDevices::dev.off(), add = TRUE)
          s$res@plots[[k]](s$res, s$popts)
        })
    })
    st$n_plots <- max(st$n_plots, length(res@plots))
    for (k in setdiff(seq_along(res@tables), seq_len(st$n_tables))) local({
      k <- k
      output[[paste0(prefix, "dl_table_", k)]] <- downloadHandler(
        filename = function() {
          s <- st$plot()
          paste0(s$analysis, "-", slugify(names(s$res@tables)[k]), ".csv")
        },
        content = function(file) utils::write.csv(st$plot()$res@tables[[k]], file, row.names = FALSE))
    })
    st$n_tables <- max(st$n_tables, length(res@tables))
  }

  # Hand each item its current state; only what really changed is set.
  observe({
    xs <- resolved()
    ids <- vapply(xs, function(x) x$item@id, character(1))
    others <- other_chapters()
    ed <- editing()
    po <- parts_open()
    structural <- !identical(ids, isolate(item_ids()))
    if (structural) {
      sync$rebuilt <- sync$rebuilt + 1L
      item_ids(ids)
    }
    for (i in seq_along(xs)) {
      x <- xs[[i]]
      id <- ids[[i]]
      st <- ensure_item(id)
      is_editing <- identical(ed, id)
      sig <- list(item = x$item, status = x$res$status, key = x$res$key, problems = x$res$problems,
                  pos = i, n = length(xs), editing = is_editing, others = others, parts_open = identical(po, id),
                  rebuilt = sync$rebuilt)
      if (!identical(sig, st$sig_card)) {
        st$sig_card <- sig
        st$card(list(item = x$item, res = x$res, pos = i, n = length(xs), editing = is_editing,
                     others = others, parts_open = identical(po, id), rebuilt = sync$rebuilt))
      }
      if (x$res$status == "ok") {
        psig <- list(key = x$res$key, popts = x$item@popts, rebuilt = sync$rebuilt)
        if (!identical(psig, st$sig_plot)) {
          st$sig_plot <- psig
          ensure_result_outputs(id, st, x$res$result)
          st$plot(list(analysis = x$item@analysis_id, res = x$res$result, popts = x$item@popts,
                       rebuilt = sync$rebuilt))
        }
      } else if (!is.null(st$sig_plot)) {
        st$sig_plot <- NULL
        st$plot(NULL)
      }
    }
    # let go of the results of items that are not shown (removed, other chapter)
    for (id in setdiff(ls(item_store), ids)) {
      st <- item_store[[id]]
      if (!is.null(st$sig_card)) {
        st$sig_card <- NULL
        st$sig_plot <- NULL
        st$card(NULL)
        st$plot(NULL)
      }
    }
  })

  # -- multiple testing across the chapter -----------------------------------
  # the card redraws only when the p-values really change
  family <- reactiveVal(NULL)
  observe({
    fam <- chapter_family(resolved())
    if (!identical(fam, isolate(family()))) family(fam)
  })
  output$family <- renderUI({
    fam <- family()
    if (is.null(fam) || nrow(fam) < 2L) return(NULL)
    studio_card(class = "family-card",
      div(class = "filter-head", studio_icon("alert", 16), h3("Multiple testing in this chapter",
                                   help_tip(c("Every test has a small chance of a false alarm. The more tests you run on the same data, the more likely at least one p-value looks significant by chance.",
                                              "An adjustment (Holm, Bonferroni, FDR) corrects the p-values for the number of tests, so the whole chapter keeps the error rate you chose."),
                                            title = "Why adjust p-values?"))),
      div(class = "callout callout-warn", studio_icon("alert", 18), p(family_warning(fam))),
      selectInput(ns("family_adjust"), "p-value adjustment across the chapter",
                  choices = adjust_choices[adjust_choices != "none"],
                  selected = adjust_method(isolate(input$family_adjust) %||% "holm"),
                  selectize = FALSE),
      uiOutput(ns("family_table")))
  })
  output$family_table <- renderUI({
    fam <- family()
    req(fam, nrow(fam) >= 2L)
    method <- adjust_method(input$family_adjust %||% "holm")
    adj <- family_adjust(fam, method)
    tagList(
      p(class = "muted", family_summary(adj, method)),
      results_table(family_display(adj), max_rows = 200L),
      p(class = "muted", "p-values from analyses that already adjust within themselves (several variables in one test) are listed unadjusted here."))
  })

  # Only the list of slots is drawn here; each card fills its own (card_<id>).
  output$items <- renderUI({
    ids <- item_ids()
    if (!length(ids)) {
      return(empty_state("chart", "Nothing in this chapter yet",
                         "Add an analysis, or write a note to keep with your results.",
                         action = picker_open_button()))
    }
    tagList(lapply(ids, function(id) uiOutput(ns(paste0("card_", id)), class = "item-slot")))
  })

  # other chapters an item can be moved to, as list(id =, title =) entries
  other_chapters <- reactive({
    chs <- state$project()@chapters
    keep <- chs[vapply(chs, function(ch) !identical(ch@id, state$active()), logical(1))]
    lapply(keep, function(ch) list(id = ch@id, title = ch@title))
  })
  observeEvent(input$item_to_chapter, {
    parts <- strsplit(input$item_to_chapter, "|", fixed = TRUE)[[1]]
    req(length(parts) == 2L)
    target <- tryCatch(project_get_chapter(state$project(), parts[[2]]), error = function(e) NULL)
    req(target)
    edit_chapter(function(p, cid) project_move_item_to_chapter(p, cid, parts[[1]], target@id))
    studio_toast(session, sprintf("Moved to \"%s\". It now uses that chapter's rows.", target@title), "success")
  })

  # -- reorder and edit notes ---------------------------------------------
  observeEvent(input$item_move, {
    parts <- strsplit(input$item_move, "|", fixed = TRUE)[[1]]
    req(length(parts) == 2L, parts[[2]] %in% c("up", "down"))
    by <- c(up = -1L, down = 1L)[[parts[[2]]]]
    edit_chapter(function(p, cid) project_move_item(p, cid, parts[[1]], by))
  })
  # which item's "Show in report" menu is open (kept open across redraws)
  parts_open <- reactiveVal(NULL)
  observeEvent(input$item_include, {
    parts <- strsplit(input$item_include, "|", fixed = TRUE)[[1]]
    req(length(parts) >= 2L)
    iid <- parts[[1]]
    key <- paste(parts[-1], collapse = "|")
    item <- tryCatch(project_get_item(state$project(), state$active(), iid), error = function(e) NULL)
    req(item)
    hide <- if (key %in% item@hide) setdiff(item@hide, key) else union(item@hide, key)
    parts_open(iid)
    edit_chapter(function(p, cid) project_update_item(p, cid, iid, hide = hide))
  })
  editing <- reactiveVal(NULL)   # id of the item whose note text is being edited
  observeEvent(state$active(), editing(NULL))
  observeEvent(input$note_edit, editing(input$note_edit))
  observeEvent(input$note_cancel, editing(NULL))
  observeEvent(input$note_save, {
    iid <- editing()
    req(iid)
    text <- trimws(input$note_edit_text)
    # notes on an analysis may be cleared; a note item may not be empty
    if (!nzchar(text) && project_get_item(state$project(), state$active(), iid)@type == "note") {
      studio_toast(session, "A note cannot be empty. Remove it instead.", "warn")
      return()
    }
    heading <- input$note_edit_title
    edit_chapter(function(p, cid) {
      if (is.null(heading)) return(project_update_item(p, cid, iid, text = text))
      project_update_item(p, cid, iid, title = trimws(heading), text = text)
    })
    editing(NULL)
  })
  observeEvent(input$item_edit, {
    state$open_item(state$active(), input$item_edit)
  })
  observeEvent(input$item_remove, {
    iid <- input$item_remove
    edit_chapter(function(p, cid) project_remove_item(p, cid, iid))
  })
  observeEvent(input$note_add, {
    text <- trimws(input$note_text)
    req(nzchar(text))
    edit_chapter(function(p, cid) project_add_item(p, cid, Item("note", text = text)))
    updateTextAreaInput(session, "note_text", value = "")
  })
}
