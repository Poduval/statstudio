# Browser history: the client keeps the URL hash in step with the view and asks
# for the last project back after a reload (www/js/studio.js). The server side
# of that is `input$studio_resume`.

saved_project <- function(id) {
  p <- project_add_chapter(Project(datasets::iris, name = "iris", data_name = "iris"), "Chapter 1")
  workspace_save(p, id)
  id
}

test_that("a reload on a project page gets the last project back, on the page it was on", {
  id <- saved_project("history-report")
  shiny::testServer(studio_server, {
    session$setInputs(studio_resume = list(id = id, view = "report"))
    expect_true(state$has_data())
    expect_equal(state$rv$view, "report")
    expect_equal(state$rv$project_id, id)
  })
})

test_that("resume sends wizard and unknown pages to the analyses page", {
  id <- saved_project("history-wizard")
  for (view in c("wiz-anova", "nonsense")) {
    shiny::testServer(studio_server, {
      session$setInputs(studio_resume = list(id = id, view = view))
      expect_equal(state$rv$view, "project")
    })
  }
})

test_that("resume ignores unsafe or unknown ids, and never replaces an open project", {
  shiny::testServer(studio_server, {
    for (bad in c("../../etc/passwd", "does-not-exist", "", NA_character_)) {
      session$setInputs(studio_resume = list(id = bad, view = "project"))
      expect_false(state$has_data())
      expect_equal(state$rv$view, "landing")
    }
  })
  id <- saved_project("history-other")
  shiny::testServer(studio_server, {
    state$set_data(datasets::iris, "iris")
    open_id <- state$rv$project_id
    session$setInputs(studio_resume = list(id = id, view = "report"))
    expect_equal(state$rv$project_id, open_id)
  })
})

test_that("going back to a page the server refuses falls back to Home", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "report")   # what a Back press asks for without a project
    expect_equal(state$rv$view, "landing")
  })
})
