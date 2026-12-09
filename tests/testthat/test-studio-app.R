test_that("the UI contains every view and one wizard per analysis", {
  html <- as.character(studio_ui())
  for (v in studio_views()) {
    expect_match(html, sprintf('data-view="%s"', v), fixed = TRUE, info = v)
  }
  for (f in .studio_css) expect_true(file.exists(file.path(studio_www(), "css", paste0(f, ".css"))), info = f)
  for (f in c(.studio_js, "theme-init")) expect_true(file.exists(file.path(studio_www(), "js", paste0(f, ".js"))), info = f)
})

test_that("each wizard module captures its own analysis", {
  state <- studio_state()
  for (a in analysis_registry()) {
    shiny::testServer(mod_wizard_server, args = list(analysis = a, state = state), {
      expect_equal(analysis@id, a@id)
    })
  }
})

test_that("router refuses analysis views until data is loaded", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "wiz-anova")
    expect_equal(state$rv$view, "landing")
    state$set_data(datasets::iris, "iris")
    expect_equal(state$rv$view, "overview")
    session$setInputs(studio_nav = "wiz-anova")
    expect_equal(state$rv$view, "wiz-anova")
    session$setInputs(studio_nav = "not-a-view")
    expect_equal(state$rv$view, "wiz-anova")
  })
})

test_that("wizard previews without touching the project, then saves one item", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  n_items <- function() length(shiny::isolate(state$rv$project)@chapters[[1]]@items)
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2",
                      opt_alternative = "two.sided", opt_mu = 0, opt_conf = 0.95,
                      opt_var_equal = FALSE)
    expect_length(issues(), 0L)
    expect_equal(run_state()$status, "idle")
    session$setInputs(preview = 1)
    st <- run_state()
    expect_equal(st$status, "ok")
    expect_equal(st$result@payload$res$test$p.value, stats::t.test(len ~ supp, datasets::ToothGrowth)$p.value)
    expect_equal(n_items(), 0L)          # a preview stores nothing
    session$setInputs(opt_conf = 0.9)    # now the preview is out of date
    expect_false(identical(shown_key(), current_key()))
    session$setInputs(comment = "OJ looks higher", save = 1)
    expect_equal(n_items(), 1L)
    item <- shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]
    expect_equal(item@opts$conf, 0.9)    # saved what the refreshed preview shows
    expect_equal(item@text, "OJ looks higher")
    expect_equal(state$rv$view, "project")
  })
})

test_that("the wizard saves which parts of the result to include", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2",
                      opt_alternative = "two.sided", opt_mu = 0, opt_conf = 0.95,
                      opt_var_equal = FALSE, preview = 1)
    plot_key <- grep("^plot:", result_parts(run_state()$result)$key, value = TRUE)[1]
    session$setInputs(include_toggle = plot_key)
    session$setInputs(include_toggle = "summary")
    session$setInputs(include_toggle = "summary")   # a second click puts it back
    session$setInputs(include_toggle = "not-a-part")  # unknown keys are ignored
    session$setInputs(save = 1)
    item <- shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]
    expect_equal(item@hide, plot_key)
  })
})

test_that("saving can target another chapter or a new chapter", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  state$update(function(p) project_add_chapter(p, "Second"))
  second <- shiny::isolate(state$rv$project)@chapters[[2]]@id
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "t2",
                      opt_alternative = "two.sided", opt_mu = 0, opt_conf = 0.95,
                      opt_var_equal = FALSE, save_chapter = second)
    session$setInputs(save = 1)
    ch <- shiny::isolate(state$rv$project)@chapters
    expect_length(ch[[1]]@items, 0L)
    expect_length(ch[[2]]@items, 1L)
    session$setInputs(save_chapter = "__new__", save = 2)
    ch <- shiny::isolate(state$rv$project)@chapters
    expect_length(ch, 3L)
    expect_length(ch[[3]]@items, 1L)
  })
})

test_that("wizard blocks Preview and Save without required variables and surfaces run errors", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  shiny::testServer(mod_wizard_server,
                    args = list(analysis = get_analysis("tests"), state = state), {
    session$setInputs(roles = list(x = list(), y = list()))
    session$setInputs(preview = 1, save = 1)
    expect_equal(run_state()$status, "idle")
    expect_length(shiny::isolate(state$rv$project)@chapters[[1]]@items, 0L)
    # chi-square with a numeric variable fails inside the engine, not the app
    session$setInputs(roles = list(x = list("len"), y = list("supp")), opt_test = "chisq")
    session$setInputs(preview = 2)
    expect_equal(run_state()$status, "error")
    expect_match(run_state()$message, "categorical")
    session$setInputs(save = 2)
    expect_length(shiny::isolate(state$rv$project)@chapters[[1]]@items, 0L)
  })
})

test_that("overview toggles a column type and rejects impossible conversions", {
  state <- studio_state()
  state$set_data(data.frame(a = c(1, 2, 3), s = c("x", "y", "z")), "d")
  shiny::testServer(mod_data_overview_server, args = list(state = state), {
    session$setInputs(toggle_type = "a")
    expect_equal(detect_type(state$data()$a), "categorical")
    session$setInputs(toggle_type = "s")
    expect_equal(detect_type(state$data()$s), "categorical")
  })
})

test_that("the project page can hide and show parts of an item", {
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth")
  state$update(function(p) {
    p <- project_add_chapter(p, "One")
    project_add_item(p, p@chapters[[1]]@id, Item("analysis", "descriptives",
      roles = list(vars = "len"), opts = list(stats = c("n", "mean"), digits = 2)))
  })
  cid <- shiny::isolate(state$rv$project)@chapters[[1]]@id
  state$set_active(cid)
  iid <- shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]@id
  shiny::testServer(mod_project_server, args = list(state = state), {
    state$go("project")   # the page computes only while it is open
    session$setInputs(item_include = paste0(iid, "|summary"))
    expect_equal(shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]@hide, "summary")
    session$setInputs(item_include = paste0(iid, "|summary"))
    expect_length(shiny::isolate(state$rv$project)@chapters[[1]]@items[[1]]@hide, 0L)
  })
  # the menu lists every part and ticks the shown ones
  res <- resolve_item(shiny::isolate(state$rv$project), cid, iid)$result
  it <- Item("analysis", "descriptives", id = "i9", hide = "summary")
  html <- as.character(item_parts_menu(it, res, identity))
  expect_match(html, "Show in report (", fixed = TRUE)
  expect_equal(lengths(regmatches(html, gregexpr("<input", html))), nrow(result_parts(res)))
})
