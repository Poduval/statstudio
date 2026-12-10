# launcher function name -> directory under inst/
apps <- c(app = "stat-studio")

test_that("every launcher is exported", {
  expect_true(all(names(apps) %in% getNamespaceExports("statstudio")))
})

test_that("every launcher has an installed app directory with app.R and assets", {
  for (dir in apps) {
    app_dir <- system.file(dir, package = "statstudio")
    expect_true(nzchar(app_dir), info = dir)
    expect_true(file.exists(file.path(app_dir, "app.R")), info = dir)
  }
  www <- system.file("stat-studio", "www", package = "statstudio")
  for (f in c("css/tokens.css", "js/dnd.js", "js/studio.js")) {
    expect_true(file.exists(file.path(www, f)), info = f)
  }
})

test_that("every app builds a shiny app object", {
  for (dir in apps) {
    app <- shiny::shinyAppDir(system.file(dir, package = "statstudio"))
    expect_s3_class(app, "shiny.appobj")
  }
  expect_s3_class(studio_app(), "shiny.appobj")
})

test_that("launchers run the matching installed app directory", {
  called <- NULL
  testthat::local_mocked_bindings(
    runApp = function(appDir, ...) called <<- c(called, basename(appDir)),
    .package = "statstudio"
  )
  app()
  expect_equal(called, unname(apps))
})

test_that("there is exactly one app and no unlisted app directories in inst/", {
  root <- system.file(package = "statstudio")
  dirs <- list.dirs(root, recursive = FALSE, full.names = FALSE)
  # Installs that keep the examples (as covr does) add R-ex/, with app.R from ?app
  dirs <- setdiff(dirs, "R-ex")
  app_dirs <- dirs[file.exists(file.path(root, dirs, "app.R"))]
  expect_setequal(app_dirs, unname(apps))
})

test_that("no object in the package hides a base R function", {
  # code run inside the namespace (covr's load script) expects the base one
  mine <- ls(asNamespace("statstudio"), all.names = TRUE)
  shared <- intersect(mine, ls(baseenv(), all.names = TRUE))
  # %||% is the one exception: the same function, needed before R 4.4
  expect_equal(setdiff(shared[!startsWith(shared, ".")], "%||%"), character())
})
