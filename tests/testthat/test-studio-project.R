tg_state <- function() {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  state
}

test_that("a dataset becomes a project with one chapter, and overrides reset views", {
  state <- tg_state()
  p <- shiny::isolate(state$rv$project)
  expect_equal(p@data_name, "ToothGrowth")
  expect_length(p@chapters, 1L)
  expect_equal(shiny::isolate(state$rv$active), p@chapters[[1]]@id)
  expect_equal(shiny::isolate(state$rv$view), "overview")

  before <- shiny::isolate(state$rv$reset)
  state$set_override("dose", "categorical")
  expect_equal(shiny::isolate(state$rv$reset), before + 1L)
  expect_true(is.factor(shiny::isolate(state$rv$data)$dose))
  expect_equal(shiny::isolate(state$rv$project)@overrides[["dose"]], "categorical")
})

test_that("ensure_chapter recreates a chapter and repairs a stale active id", {
  state <- tg_state()
  state$update(function(p) project_remove_chapter(p, p@chapters[[1]]@id))
  p <- shiny::isolate(state$rv$project)
  expect_length(p@chapters, 1L)
  expect_equal(shiny::isolate(state$rv$active), p@chapters[[1]]@id)
  state$set_active("c999")
  state$ensure_chapter()
  expect_equal(shiny::isolate(state$rv$active), p@chapters[[1]]@id)
})

test_that("router: project needs data, and entering a wizard starts it clean", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "project")
    expect_equal(state$rv$view, "landing")
    state$set_data(datasets::iris, "iris")
    session$setInputs(studio_nav = "project")
    expect_equal(state$rv$view, "project")
    n <- state$rv$reset
    session$setInputs(studio_nav = "wiz-anova")
    expect_equal(state$rv$reset, n + 1L)
  })
})

test_that("saving a wizard adds one item to the active chapter; a new visit adds another", {
  state <- tg_state()
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2",
                      opt_alternative = "two.sided", opt_mu = 0, opt_conf = 0.95,
                      opt_var_equal = FALSE)
    session$setInputs(preview = 1)
    expect_equal(run_state()$status, "ok")
    expect_length(state$rv$project@chapters[[1]]@items, 0L)
    session$setInputs(save = 1)
    items <- state$rv$project@chapters[[1]]@items
    expect_length(items, 1L)
    expect_equal(items[[1]]@roles$x, "len")
    expect_equal(items[[1]]@opts$conf, 0.95)

    state$bump_reset()          # a new visit starts a new analysis
    session$setInputs(roles = list(x = list("len"), y = list("supp")))
    session$setInputs(save = 2)
    expect_length(state$rv$project@chapters[[1]]@items, 2L)
  })
})

test_that("the wizard analyses the chapter's filtered rows and says so when the filter is empty", {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) project_set_chapter(p, cid,
    filter = RowFilter(list(FilterCondition("supp", "==", "VC")))))
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("descriptives"), state = state), {
    session$setInputs(roles = list(vars = list("len"), group = list()),
                      opt_stats = "n", opt_digits = 2)
    session$setInputs(preview = 1)
    expect_equal(run_state()$status, "ok")
    expect_equal(nrow(run_state()$result@payload$data), 30L)
  })
  state$update(function(p) project_set_chapter(p, cid,
    filter = RowFilter(list(FilterCondition("len", ">", 1000)))))
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("descriptives"), state = state), {
    session$setInputs(roles = list(vars = list("len"), group = list()))
    expect_match(issues()[1], "no rows")
  })
})

test_that("project view: filters, chapters, notes and items", {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, cid, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2))))
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")   # the page computes only while it is open
    expect_match(output$subtitle, "ToothGrowth")
    expect_match(items_html(output, state), "Descriptive statistics")

    # filter
    session$setInputs(f_col = "supp", f_op = "==", f_val = "VC", f_add = 1)
    f <- state$rv$project@chapters[[1]]@filter
    expect_equal(describe_filter(f), "supp = VC")
    expect_equal(output$row_count, "30 of 60 rows")
    session$setInputs(f_col = "len", f_op = ">", f_val = NA, f_add = 2)   # rejected: no value
    expect_length(state$rv$project@chapters[[1]]@filter@conditions, 1L)
    session$setInputs(filter_remove = "1")
    expect_length(state$rv$project@chapters[[1]]@filter@conditions, 0L)
    session$setInputs(f_combine = "or")
    expect_equal(state$rv$project@chapters[[1]]@filter@combine, "or")

    # rename, duplicate, add, select, delete
    session$setInputs(chapter_title = "Overall")
    expect_equal(state$rv$project@chapters[[1]]@title, "Overall")
    session$setInputs(chapter_dup = 1)
    expect_equal(vapply(state$rv$project@chapters, function(ch) ch@title, ""),
                 c("Overall", "Overall (copy)"))
    expect_equal(state$rv$active, state$rv$project@chapters[[2]]@id)
    session$setInputs(chapter_add = 1)
    expect_length(state$rv$project@chapters, 3L)
    session$setInputs(select_chapter = state$rv$project@chapters[[1]]@id)
    expect_equal(state$rv$active, state$rv$project@chapters[[1]]@id)
    session$setInputs(chapter_del = 2)
    expect_length(state$rv$project@chapters, 2L)
    expect_true(state$rv$active %in% vapply(state$rv$project@chapters, function(ch) ch@id, ""))

    # notes and items
    session$setInputs(note_text = "  Remember this  ", note_add = 1)
    ch <- project_get_chapter(state$rv$project, state$rv$active)
    expect_equal(vapply(ch@items, function(i) i@type, ""), c("analysis", "note")[seq_along(ch@items)])
    note <- ch@items[[length(ch@items)]]
    expect_equal(note@text, "Remember this")
    session$setInputs(item_remove = note@id)
    expect_length(project_get_chapter(state$rv$project, state$rv$active)@items, length(ch@items) - 1L)
  })
})

test_that("a project file opened on the landing page replaces the project", {
  p <- Project(datasets::PlantGrowth, "Plants", "PlantGrowth")
  p <- project_add_chapter(p, "Only chapter")
  f <- tempfile(fileext = ".ssproj")
  save_project(p, f)
  state <- studio_state()
  shiny::testServer(mod_landing_server, args = list(state = state), {
    session$setInputs(project_file = data.frame(name = "plants.ssproj", datapath = f))
    expect_equal(state$rv$project@name, "Plants")
    expect_equal(state$rv$view, "project")
    expect_equal(state$rv$active, p@chapters[[1]]@id)
  })
  bad <- tempfile(); writeLines("nope", bad)
  state2 <- studio_state()
  shiny::testServer(mod_landing_server, args = list(state = state2), {
    session$setInputs(project_file = data.frame(name = "x.ssproj", datapath = bad))
    expect_false(state2$has_data())
  })
})

edit_state <- function(roles = list(x = "len", y = "supp")) {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, cid, Item("analysis", "tests", roles = roles,
    opts = list(test = "t2", alternative = "two.sided", mu = 0, conf = 0.95, var_equal = FALSE))))
  state
}
first_item <- function(state) shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]

test_that("open_item selects the chapter, the analysis view and counts re-opens", {
  state <- edit_state()
  cid <- shiny::isolate(state$rv$active)
  iid <- first_item(state)@id
  state$open_item(cid, iid)
  expect_equal(shiny::isolate(state$rv$view), "wiz-tests")
  expect_equal(shiny::isolate(state$rv$edit)$item, iid)
  expect_equal(shiny::isolate(state$rv$edit)$n, 1L)
  state$open_item(cid, iid)
  expect_equal(shiny::isolate(state$rv$edit)$n, 2L)
  state$update(function(p) project_add_item(p, cid, Item("note", text = "n")))
  note <- shiny::isolate(state$rv$project)@chapters[[1]]@items[[2]]@id
  expect_error(state$open_item(cid, note), "Only analyses")
  expect_error(state$open_item(cid, "i99"), "No item")
})

test_that("the project view's Edit button opens the item in its wizard", {
  state <- edit_state()
  iid <- first_item(state)@id
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")   # the page computes only while it is open
    session$setInputs(item_edit = iid)
    expect_equal(state$rv$view, "wiz-tests")
    expect_equal(state$rv$edit$item, iid)
  })
})

test_that("an opened item shows its results, and saving updates the same item", {
  state <- edit_state()
  state$open_item(shiny::isolate(state$rv$active), first_item(state)@id)
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$flushReact()          # the observer for the pending edit runs here
    expect_equal(run_state()$status, "ok")
    expect_true(editing())
    expect_equal(bound()$item, first_item(state)@id)

    # the browser echoes the restored slots and options back
    session$setInputs(roles = list(x = list("len"), y = list("supp")),
                      opt_test = "t2", opt_alternative = "two.sided", opt_mu = 0,
                      opt_conf = 0.9, opt_var_equal = FALSE)
    session$setInputs(save = 1)
    items <- state$rv$project@chapters[[1]]@items
    expect_length(items, 1L)
    expect_equal(items[[1]]@opts$conf, 0.9)
  })
})

test_that("another analysis' wizard ignores the edit, and a broken item opens with its error", {
  state <- edit_state(roles = list(x = "no_such_column", y = "supp"))
  state$open_item(shiny::isolate(state$rv$active), first_item(state)@id)
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("anova"), state = state), {
    session$flushReact()
    expect_null(bound())
    expect_equal(run_state()$status, "idle")
  })
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$flushReact()
    expect_equal(run_state()$status, "error")
    expect_match(run_state()$message, "no_such_column")
    expect_equal(bound()$item, first_item(state)@id)
  })
})

test_that("project view: reorder items and chapters, edit notes", {
  state <- tg_state()
  cid <- shiny::isolate(state$rv$active)
  state$update(function(p) {
    p <- project_add_item(p, cid, Item("note", text = "first"))
    p <- project_add_item(p, cid, Item("note", text = "second"))
    project_add_chapter(p, "Other")
  })
  texts <- function() vapply(project_get_chapter(state$rv$project, cid)@items, function(i) i@text, "")
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")   # the page computes only while it is open
    ids <- vapply(project_get_chapter(state$rv$project, cid)@items, function(i) i@id, "")
    session$setInputs(item_move = paste0(ids[[1]], "|down"))
    expect_equal(texts(), c("second", "first"))
    session$setInputs(item_move = paste0(ids[[1]], "|down"))     # already last: no change
    expect_equal(texts(), c("second", "first"))
    session$setInputs(item_move = paste0(ids[[1]], "|sideways"))  # ignored
    expect_equal(texts(), c("second", "first"))

    session$setInputs(chapter_move = "down")
    expect_equal(vapply(state$rv$project@chapters, function(ch) ch@title, ""), c("Other", "Chapter 1"))
    expect_equal(state$rv$active, cid)                            # still on the same chapter
    session$setInputs(chapter_move = "up")
    expect_equal(state$rv$project@chapters[[1]]@id, cid)

    # edit a note: the editor appears, empty text is refused, cancel keeps the text
    session$setInputs(note_edit = ids[[1]])
    expect_match(items_html(output, state), "note_edit_text", fixed = TRUE)
    session$setInputs(note_edit_text = "  ", note_save = 1)
    expect_equal(texts(), c("second", "first"))
    session$setInputs(note_edit_text = "changed", note_cancel = 1)
    expect_equal(texts(), c("second", "first"))
    expect_no_match(items_html(output, state), "note_edit_text", fixed = TRUE)

    session$setInputs(note_edit = ids[[1]])
    session$setInputs(note_edit_text = "  rewritten \n text ", note_save = 2)
    expect_equal(texts(), c("second", "rewritten \n text"))   # "first" had moved to position 2
    expect_equal(project_get_chapter(state$rv$project, cid)@items[[2]]@id, ids[[1]])
  })
})

test_that("the report follows the order of chapters and items", {
  p <- Project(datasets::iris, "Order")
  p <- project_add_chapter(p, "Alpha"); p <- project_add_chapter(p, "Beta")
  p <- project_move_chapter(p, p@chapters[[1]]@id, 1L)
  html <- build_report(p)
  expect_lt(regexpr("1. Beta", html, fixed = TRUE), regexpr("2. Alpha", html, fixed = TRUE))
})

test_that("project view: the Move to menu lists other chapters and moves the item", {
  state <- tg_state()
  c1 <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, c1, Item("note", text = "movable")))
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")   # the page computes only while it is open
    expect_no_match(items_html(output, state), "Move to", fixed = TRUE)  # one chapter only
    state$update(function(p) project_add_chapter(p, "Second"))
    session$flushReact()
    c2 <- state$rv$project@chapters[[2]]@id
    html <- items_html(output, state)
    expect_match(html, "Move to", fixed = TRUE)
    expect_match(html, "Second", fixed = TRUE)
    iid <- state$rv$project@chapters[[1]]@items[[1]]@id
    session$setInputs(item_to_chapter = paste0(iid, "|", c2))
    expect_length(project_get_chapter(state$rv$project, c1)@items, 0L)
    expect_equal(project_get_chapter(state$rv$project, c2)@items[[1]]@id, iid)
    session$setInputs(item_to_chapter = paste0(iid, "|c99"))          # unknown target: ignored
    session$setInputs(item_to_chapter = "garbage")
    expect_length(project_get_chapter(state$rv$project, c2)@items, 1L)
  })
})

test_that("project view: every item has its own card and plots, and editing one leaves the others alone", {
  state <- tg_state()
  c1 <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, c1, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2))))
  state$update(function(p) project_add_item(p, c1, Item("note", text = "first")))
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")   # the page computes only while it is open
    session$flushReact()
    ids <- vapply(project_get_chapter(shiny::isolate(state$project()), c1)@items,
                  function(it) it@id, character(1))
    card <- function(i) paste(output[[paste0("card_", ids[[i]])]]$html, collapse = "")
    before <- card(1)
    expect_match(before, "Descriptive statistics")
    expect_false(is.null(output[[paste0(ids[[1]], "_plot_1")]]))   # plots exist once per item

    state$update(function(p) project_update_item(p, c1, ids[[2]], text = "changed"))
    session$flushReact()
    expect_identical(card(1), before)            # the analysis card is untouched
    expect_match(card(2), "changed")

    state$update(function(p) project_remove_item(p, c1, ids[[2]]))
    session$flushReact()
    expect_match(items_html(output, state), "Descriptive statistics")
  })
})

test_that("project view: nothing is computed while another page is open", {
  state <- tg_state()
  c1 <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, c1, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2))))
  runs <- 0L
  testthat::local_mocked_bindings(resolve_item = function(...) { runs <<- runs + 1L; NULL })
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("overview")
    session$flushReact()
    expect_equal(runs, 0L)
  })
})

test_that("project view: only the first analyses compute at once, the rest on request; edits do not recompute", {
  state <- tg_state()
  c1 <- shiny::isolate(state$rv$active)
  add <- function(p) project_add_item(p, c1, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2)))
  for (i in seq_len(.eager_items + 1L)) state$update(add)
  ids <- vapply(project_get_chapter(shiny::isolate(state$project()), c1)@items,
                function(it) it@id, character(1))
  runs <- 0L
  real <- resolve_item
  testthat::local_mocked_bindings(resolve_item = function(...) { runs <<- runs + 1L; real(...) })
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")
    session$flushReact()
    card <- function(i) paste(output[[paste0("card_", ids[[i]])]]$html, collapse = "")
    expect_equal(runs, .eager_items)
    expect_match(card(length(ids)), "Not computed yet", fixed = TRUE)
    expect_no_match(card(1), "Not computed yet", fixed = TRUE)

    state$update(function(p) project_update_item(p, c1, ids[[1]], text = "a note"))   # not a new result
    session$flushReact()
    expect_equal(runs, .eager_items)

    session$setInputs(item_load = ids[[length(ids)]])
    expect_equal(runs, .eager_items + 1L)
    expect_no_match(card(length(ids)), "Not computed yet", fixed = TRUE)
    expect_match(card(length(ids)), "Descriptive statistics")
  })
})

test_that("data changes drop earlier 'compute now' requests", {
  state <- tg_state()
  c1 <- shiny::isolate(state$rv$active)
  add <- function(p) project_add_item(p, c1, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2)))
  for (i in seq_len(.eager_items + 1L)) state$update(add)
  ids <- vapply(project_get_chapter(shiny::isolate(state$project()), c1)@items,
                function(it) it@id, character(1))
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")
    session$setInputs(item_load = ids[[length(ids)]])
    card <- function() paste(output[[paste0("card_", ids[[length(ids)]])]]$html, collapse = "")
    expect_no_match(card(), "Not computed yet", fixed = TRUE)
    state$set_override("dose", "categorical")      # new data
    session$flushReact()
    expect_match(card(), "Not computed yet", fixed = TRUE)
  })
})

test_that("the autosave skips a project that is already saved", {
  ws <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = ws)
  saves <- 0L
  real <- workspace_save
  testthat::local_mocked_bindings(workspace_save = function(...) { saves <<- saves + 1L; real(...) })
  shiny::testServer(studio_server, {
    state$set_data(datasets::ToothGrowth, "ToothGrowth")
    session$elapse(2000); session$flushReact()
    expect_equal(saves, 1L)                           # a new project is written once
    id <- state$rv$project_id
    state$set_project(workspace_load(id), view = "project", id = id)   # opened from the workspace
    session$elapse(2000); session$flushReact()
    expect_equal(saves, 1L)                           # unchanged: not written again
    state$update(function(p) project_add_chapter(p, "Two"))
    session$flushReact()                              # the debounce starts counting here
    session$elapse(2000); session$flushReact()
    expect_equal(saves, 2L)
  })
})

test_that("manual updating: nothing runs by itself, edits mark results outdated, Update results refreshes them", {
  state <- tg_state()
  c1 <- shiny::isolate(state$rv$active)
  state$update(function(p) project_add_item(p, c1, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2))))
  iid <- project_get_chapter(shiny::isolate(state$project()), c1)@items[[1]]@id
  state$set_auto(FALSE)
  runs <- 0L
  real <- resolve_item
  testthat::local_mocked_bindings(resolve_item = function(...) { runs <<- runs + 1L; real(...) })
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")
    session$flushReact()
    card <- function() paste(output[[paste0("card_", iid)]]$html, collapse = "")
    expect_equal(runs, 0L)
    expect_match(card(), "Updating is manual", fixed = TRUE)
    expect_match(as.character(output$update_bar$html), "1 analysis is not up to date", fixed = TRUE)

    session$setInputs(update_all = 1)
    expect_equal(runs, 1L)
    expect_match(card(), "Descriptive statistics")
    expect_no_match(card(), "Outdated", fixed = TRUE)
    expect_match(as.character(output$update_bar$html), "up to date", fixed = TRUE)

    state$update(function(p) project_update_item(p, c1, iid, opts = list(stats = c("mean", "sd"), digits = 2)))
    session$flushReact()
    expect_equal(runs, 1L)                              # the edit did not recalculate
    expect_match(card(), "Outdated", fixed = TRUE)      # old result, marked
    expect_match(card(), "Descriptive statistics")

    session$setInputs(item_refresh = iid)
    expect_equal(runs, 2L)
    expect_no_match(card(), "Outdated", fixed = TRUE)
  })
})

test_that("the update switch follows the project and the size of the data", {
  state <- tg_state()
  expect_true(shiny::isolate(state$auto()))
  state$set_auto(FALSE)
  expect_false(shiny::isolate(state$auto()))
  big <- data.frame(a = seq_len(.auto_max_rows + 1L))
  state2 <- studio_state()
  state2$set_data(big, "big")
  expect_false(shiny::isolate(state2$auto()))          # large data start manual
  state2$set_auto(TRUE)
  expect_true(shiny::isolate(state2$auto()))           # unless the user chose otherwise
  # saved with the project; projects that never chose it write nothing
  p <- shiny::isolate(state$project())
  expect_false(project_from_list(project_to_list(p))@auto_update)
  q <- shiny::isolate(tg_state()$project())
  expect_null(project_to_list(q)$auto_update)
  expect_true(is.na(project_from_list(project_to_list(q))@auto_update))
})

test_that("an analysis card has a result line and a menu with move and remove", {
  res <- list(status = "ok", result = AnalysisResult(summary = "Groups differ. More text follows."))
  item <- Item(analysis_id = "anova")
  html <- as.character(item_card(item, res, shiny::NS("p"), pos = 1L, n = 2L,
                                 other_chapters = list(list(id = "c2", title = "Second"))))
  sub <- regmatches(html, regexpr('<p class="item-sub">[^<]*</p>', html))
  expect_equal(sub, '<p class="item-sub">Groups differ.</p>')   # first sentence only
  expect_match(html, "item-toggle", fixed = TRUE)
  expect_match(html, "p-item_move", fixed = TRUE)
  expect_match(html, "Move to Second", fixed = TRUE)
  expect_match(html, "p-item_remove", fixed = TRUE)
  expect_false(grepl("|up", html, fixed = TRUE))   # first item: no Move up
})
