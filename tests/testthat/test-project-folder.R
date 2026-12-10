demo_folder_project <- function() {
  p <- Project(datasets::ToothGrowth, name = "Tooth growth", data_name = "ToothGrowth")
  p <- project_add_chapter(p, "Chapter 1")
  project_add_item(p, p@chapters[[1L]]@id, Item("analysis", "descriptives",
    roles = list(vars = "len"), opts = list(stats = "mean", digits = 2)))
}

test_that("the project folder holds source data, 1_data.R, data.RData, 2_analysis.R and the report", {
  p <- demo_folder_project()
  zip <- tempfile(fileext = ".zip")
  write_project_folder_zip(p, zip, "qmd")
  files <- utils::unzip(zip, list = TRUE)$Name
  expect_true(all(startsWith(files, "tooth-growth/")))
  for (f in c("toothgrowth.csv", "1_data.R", "data.RData", "2_analysis.R", "3_report.qmd",
              "3_report.html", "tooth-growth.Rproj")) {
    expect_true(paste0("tooth-growth/", f) %in% files, info = f)
  }
  out <- withr::local_tempdir()
  utils::unzip(zip, exdir = out)
  dir <- file.path(out, "tooth-growth")
  env <- new.env()
  load(file.path(dir, "data.RData"), envir = env)
  expect_equal(ls(env), "data")
  expect_equal(env$data, project_data(p))
  code <- function(f) paste(readLines(file.path(dir, f), warn = FALSE), collapse = "\n")
  expect_match(code("1_data.R"), "Step 1 (data)", fixed = TRUE)
  expect_match(code("2_analysis.R"), "load(\"data.RData\")", fixed = TRUE)
  expect_false(grepl("read.csv", code("2_analysis.R"), fixed = TRUE))
  expect_match(code("3_report.qmd"), "format:", fixed = TRUE)
})

test_that("1_data.R then 2_analysis.R run in the project folder and rebuild the prepared data", {
  p <- demo_folder_project()
  p <- project_add_step(p, prep_filter(RowFilter(list(FilterCondition("supp", "==", "VC")))))
  p <- project_add_step(p, prep_transform("log_len", "len", "log"))
  dir <- withr::local_tempdir()
  write_project_folder(p, dir, "qmd")
  shipped <- new.env(); load(file.path(dir, "data.RData"), envir = shipped)
  unlink(file.path(dir, "data.RData"))
  withr::with_dir(dir, {
    ge <- new.env()
    sys.source("1_data.R", envir = ge)
    expect_true(file.exists("data.RData"))
    rebuilt <- new.env(); load("data.RData", envir = rebuilt)
    expect_equal(rebuilt$data, shipped$data)
    expect_error(suppressMessages(utils::capture.output(sys.source("2_analysis.R", envir = new.env()))), NA)
  })
})

test_that("R Markdown can replace Quarto, and any data size gets its CSV", {
  p <- Project(data.frame(x = rnorm(30000), y = rnorm(30000)), name = "Big", data_name = "big")
  p <- project_add_chapter(p, "Chapter 1")
  dir <- withr::local_tempdir()
  files <- write_project_folder(p, dir, "rmd")
  expect_true(all(c("big.csv", "1_data.R", "data.RData", "2_analysis.R", "3_report.Rmd",
                    "3_report.html", "big.Rproj") %in% files))
  expect_false("3_report.qmd" %in% files)
})

test_that("the landing page makes every export from a project row", {
  dir <- withr::local_tempdir()
  withr::local_options(statstudio.workspace = dir)
  state <- studio_state()
  state$set_data(datasets::ToothGrowth, "ToothGrowth", name = "Tooth growth")
  testServer(mod_landing_server, args = list(state = state), {
    html <- as.character(output$projects$html)   # listed at once, before the first autosave
    for (label in c("Tooth growth", "Report (HTML)", "Quarto (.qmd)", "R Markdown (.Rmd)",
                    "Markdown (.md)", "View R code", "Data (CSV)", "Project file (.ssproj)")) {
      expect_match(html, label, fixed = TRUE)
    }
    pid <- state$rv$project_id
    zip <- output[[paste0("folder_", pid)]]
    expect_true(any(grepl("data.RData", utils::unzip(zip, list = TRUE)$Name, fixed = TRUE)))
    csv <- utils::read.csv(output[[paste0("data_", pid)]])
    expect_equal(dim(csv), dim(datasets::ToothGrowth))
    reopened <- load_project(output[[paste0("file_", pid)]])
    expect_equal(reopened@name, "Tooth growth")
  })
})

test_that("a new project needs a name only optionally and starts the data step", {
  state <- studio_state()
  f <- tempfile(fileext = ".csv")
  utils::write.csv(data.frame(a = 1:5, b = c(2, 4, 1, 5, 3)), f, row.names = FALSE)
  testServer(mod_newproject_server, args = list(state = state), {
    session$setInputs(name = "My study", sep = "auto", dec = ".", header = TRUE,
                      file = data.frame(name = "data.csv", datapath = f))
    expect_equal(state$project()@name, "My study")
    expect_equal(state$project()@data_name, "data")
    expect_equal(state$rv$view, "overview")
  })
  state2 <- studio_state()
  testServer(mod_newproject_server, args = list(state = state2), {
    session$setInputs(name = "  ", sep = "auto", dec = ".", header = TRUE,
                      file = data.frame(name = "plants.csv", datapath = f))
    expect_equal(state2$project()@name, "plants")
  })
})

test_that("the router allows the new-project page without data", {
  shiny::testServer(studio_server, {
    session$setInputs(studio_nav = "new")
    expect_equal(state$rv$view, "new")
    session$setInputs(studio_nav = "overview")
    expect_equal(state$rv$view, "landing")
  })
})
