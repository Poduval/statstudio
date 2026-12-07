# ==== Project workspace: server ====
# Chapters (outline, title, order). The chapter's filter and its items are
# in mod-project-filter-server.R and mod-project-items-server.R. Every edit goes through
# `state$update()` with the pure `project_*` helpers (project-model.R).


#' Server of the project module.
#'
#' @param id Module id.
#' @param state The shared `studio_state()`.
#' @return Called for its side effects.
#' @noRd
mod_project_server <- function(id, state) {
  moduleServer(id, function(input, output, session) {
    ns <- session$ns

    # the active chapter (re-read whenever the project changes)
    chapter <- reactive({
      req(state$has_data(), state$active())
      ch <- tryCatch(project_get_chapter(state$project(), state$active()),
                     error = function(e) NULL)
      req(ch)
      ch
    })
    edit_chapter <- function(fn) {
      cid <- state$active()
      state$update(function(p) fn(p, cid))
    }

    output$subtitle <- renderText({
      d <- state$data()
      sprintf("Data: %s (%s rows, %d columns). Chapters group analyses and share a row filter.",
              state$project()@data_name, format(nrow(d), big.mark = ","), ncol(d))
    })

    # -- outline ---------------------------------------------------------------
    output$outline <- renderUI({
      p <- state$project()
      req(p)
      act <- state$active()
      # numbers are automatic (position in the project) and match the report;
      # the list is a drag-and-drop target (www/js/project.js)
      div(class = "outline-list", `data-reorder-input` = ns("chapter_reorder"),
        lapply(seq_along(p@chapters), function(i) {
          ch <- p@chapters[[i]]
          n <- length(ch@items)
          tags$button(type = "button", draggable = "true", `data-chapter-id` = ch@id,
                      class = if (identical(ch@id, act)) "outline-item is-active" else "outline-item",
                      `data-set-input` = ns("select_chapter"), `data-value` = ch@id,
                      title = "Drag to reorder. Double-click to rename.",
                      span(class = "ol-num", paste0(i, ".")),
                      span(class = "ol-title", ch@title),
                      span(class = "ol-meta", sprintf("%d item%s", n, if (n == 1L) "" else "s"),
                           if (length(ch@filter@conditions)) " \u00b7 filtered"))
        }))
    })
    observeEvent(input$chapter_reorder, {
      ids <- as.character(unlist(input$chapter_reorder))
      p <- tryCatch(project_reorder_chapters(state$project(), ids), error = function(e) NULL)
      if (!is.null(p)) state$update(function(old) project_reorder_chapters(old, ids))
    })
    output$chapter_num <- renderText({
      p <- state$project()
      ids <- vapply(p@chapters, function(ch) ch@id, character(1))
      pos <- match(state$active(), ids)
      req(!is.na(pos))
      sprintf("Chapter %d", pos)
    })
    observeEvent(input$select_chapter, state$set_active(input$select_chapter))

    observeEvent(input$chapter_add, {
      state$update(function(p) project_add_chapter(p, paste("Chapter", length(p@chapters) + 1L)))
      state$set_active(state$project()@chapters[[length(state$project()@chapters)]]@id)
    })
    output$chapter_move <- renderUI({
      p <- state$project()
      ids <- vapply(p@chapters, function(ch) ch@id, character(1))
      pos <- match(state$active(), ids)
      req(!is.na(pos))
      tagList(
        move_button(ns("chapter_move"), "up", "Move chapter up", disabled = pos == 1L),
        move_button(ns("chapter_move"), "down", "Move chapter down", disabled = pos == length(ids)))
    })
    observeEvent(input$chapter_move, {
      by <- c(up = -1L, down = 1L)[[input$chapter_move]]
      cid <- state$active()
      state$update(function(p) project_move_chapter(p, cid, by))
    })
    observeEvent(input$chapter_dup, {
      cid <- state$active()
      idx <- chapter_index(state$project(), cid)
      state$update(function(p) project_duplicate_chapter(p, cid))
      state$set_active(state$project()@chapters[[idx + 1L]]@id)
      studio_toast(session, "Chapter duplicated. Change its filter to compare another subset.", "success")
    })
    observeEvent(input$chapter_del, {
      cid <- state$active()
      idx <- chapter_index(state$project(), cid)
      state$update(function(p) project_remove_chapter(p, cid))
      ids <- vapply(state$project()@chapters, function(ch) ch@id, character(1))
      state$set_active(ids[[min(idx, length(ids))]])
    })

    # -- chapter title (only re-rendered when the active chapter changes) ------
    output$chapter_head <- renderUI({
      cid <- state$active()
      req(cid)
      state$rv$view   # the title may have been changed in the report preview
      ch <- isolate(project_get_chapter(state$project(), cid))
      textInput(ns("chapter_title"), NULL, value = ch@title, width = "100%")
    })
    observeEvent(input$chapter_title, {
      title <- trimws(input$chapter_title)
      req(nzchar(title))
      if (!identical(title, chapter()@title)) {
        edit_chapter(function(p, cid) project_set_chapter(p, cid, title = title))
      }
    })

    project_filter_server(input, output, session, state, chapter, edit_chapter)
    project_items_server(input, output, session, state, chapter, edit_chapter)
  })
}
