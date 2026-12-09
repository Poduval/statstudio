# Switching between projects in one session: each keeps its own data,
# analyses and workspace file, and nothing edited last is lost.

add_desc <- function(state) {
  state$update(function(p) {
    project_add_item(p, p@chapters[[1L]]@id, Item("analysis", "descriptives"))
  })
}

test_that("a second project does not inherit the first one's analyses or data", {
  state <- studio_state()
  state$set_data(datasets::iris, "iris", name = "First")
  add_desc(state)
  shiny::isolate(expect_length(state$rv$project@chapters[[1L]]@items, 1L))
  id_a <- shiny::isolate(state$rv$project_id)

  state$set_data(datasets::ToothGrowth, "ToothGrowth", name = "Second")
  shiny::isolate({
    expect_equal(state$rv$project@data_name, "ToothGrowth")
    expect_true("len" %in% names(state$rv$data))
    expect_false("Sepal.Length" %in% names(state$rv$data))
    expect_length(state$rv$project@chapters[[1L]]@items, 0L)
    expect_false(identical(state$rv$project_id, id_a))
  })
})

# testServer runs the debounced autosave one tick late, so settle takes two.
settle <- function(session) {
  session$elapse(2000)
  session$elapse(2000)
}

test_that("autosave keeps the last edit of a project that is switched away from", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  shiny::testServer(studio_server, {
    state$set_data(datasets::iris, "iris", name = "First")
    id_a <- state$rv$project_id
    add_desc(state)
    settle(session)                      # one analysis of A is saved
    add_desc(state)                      # second edit of A ...
    state$set_data(datasets::ToothGrowth, "ToothGrowth", name = "Second")
    settle(session)                      # ... B opens before the debounce fires
    id_b <- state$rv$project_id

    d <- workspace_list(dir)
    expect_setequal(d$id, c(id_a, id_b))
    # BUG (reproduced): the debounce only sees B, so A's second analysis is lost
    expect_equal(d$analyses[d$id == id_a], 2L)
    expect_equal(d$analyses[d$id == id_b], 0L)
  })
})

test_that("reopening a saved project from the workspace restores its own content", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  shiny::testServer(studio_server, {
    state$set_data(datasets::iris, "iris", name = "First")
    add_desc(state)
    id_a <- state$rv$project_id
    settle(session)
    state$set_data(datasets::ToothGrowth, "ToothGrowth", name = "Second")
    settle(session)
    id_b <- state$rv$project_id

    open_workspace_project(session, state, id_a)
    expect_equal(state$rv$project_id, id_a)
    expect_equal(state$rv$project@data_name, "iris")
    expect_length(state$rv$project@chapters[[1L]]@items, 1L)
    settle(session)
    open_workspace_project(session, state, id_b)
    expect_equal(state$rv$project@data_name, "ToothGrowth")
    expect_length(state$rv$project@chapters[[1L]]@items, 0L)
  })
})
