test_that("the picker lists every analysis with its goals and a search box", {
  html <- as.character(mod_picker_ui("picker"))
  for (a in analysis_registry()) {
    expect_match(html, paste0('data-value="wiz-', a@id, '"'), fixed = TRUE, info = a@id)
  }
  for (id in names(analysis_categories())) {
    expect_match(html, paste0('data-picker-cat="', id, '"'), fixed = TRUE, info = id)
  }
  expect_match(html, "picker-search", fixed = TRUE)
  # search finds a method by name through data-text
  tests_row <- as.character(picker_row(get_analysis("tests")))
  expect_match(tests_row, "t-test", fixed = TRUE)
  expect_match(tests_row, 'data-cats="compare relate"', fixed = TRUE)
})

test_that("the hub page is gone: the router ignores it", {
  expect_false("hub" %in% studio_views())
  shiny::testServer(studio_server, {
    state$set_data(datasets::iris, "iris")
    session$setInputs(studio_nav = "hub")
    expect_equal(state$rv$view, "overview")
  })
})

test_that("the picker names the chapter an analysis will join", {
  state <- studio_state()
  state$set_data(datasets::iris, "iris")
  shiny::testServer(mod_picker_server, args = list(state = state), {
    expect_match(output$target, "Chapter 1")
  })
})

test_that("the wizard is one page with Save, and has a plot options card only when there are plot inputs", {
  html <- function(id) as.character(mod_wizard_ui(paste0("wiz_", id), get_analysis(id)))
  expect_match(html("descriptives"), "plot-options-card", fixed = TRUE)
  expect_match(html("descriptives"), 'id="wiz_descriptives-plot_options"', fixed = TRUE)
  expect_no_match(html("tests"), "plot-options-card", fixed = TRUE)
  expect_no_match(html("descriptives"), "stepper", fixed = TRUE)
  expect_match(html("tests"), "Save to project", fixed = TRUE)
  # three panes: variables | build (variables, options) | result
  for (cls in c("data-pane", "build-pane", "result-pane")) expect_match(html("anova"), cls, fixed = TRUE)
})

test_that("help_tip builds a labelled button and a popover that point at each other", {
  tip <- as.character(help_tip(c("First.", "Second."), title = "What?"))
  id <- sub('.*popovertarget="([^"]+)".*', "\\1", tip)
  expect_match(tip, sprintf('id="%s"', id), fixed = TRUE)
  expect_match(tip, 'aria-label="More information: What?"', fixed = TRUE)
  expect_match(tip, 'popover="auto"', fixed = TRUE)
  expect_equal(lengths(regmatches(tip, gregexpr("help-pop-p", tip, fixed = TRUE))), 2L)
  # no block elements, so it is valid inside headings and table headers
  expect_no_match(tip, "<div|<p>")
  # the id follows the text, and differs between tips
  expect_equal(as.character(help_tip("A")), as.character(help_tip("A")))
  expect_false(identical(tip_id("A"), tip_id("B")))
})

test_that("explanations sit where users get stuck", {
  has_tip <- function(x) grepl("help-tip", as.character(x), fixed = TRUE)
  expect_true(has_tip(mod_project_ui("p")))
  expect_true(has_tip(mod_wizard_ui("w", get_analysis("anova"))))
  expect_true(has_tip(mod_data_prep_ui("d")))
  expect_true(has_tip(mod_report_ui("r")))
  expect_true(has_tip(mod_landing_ui("l")))
  expect_true(has_tip(profile_table(profile_data(datasets::iris), "toggle")))
  # the type tip only makes sense where the type can be switched
  expect_false(has_tip(profile_table(profile_data(datasets::iris))))
})
