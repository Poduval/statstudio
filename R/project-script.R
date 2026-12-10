# ==== Project: R script export ====
# A plain R script that reproduces the project's analyses with base R (stats,
# graphics, utils), no dependency on this package. Layout: data and column
# types, then per chapter its row subset and per item the code of that
# analysis. Each analysis writes its own code (`Analysis@script`, files
# script-<name>.R) and assigns its main result to a variable `r<N>`.
#
# Everything user-typed (names, titles, notes, values) is either turned into
# R literals with deparse() or put in comments with line breaks removed, so
# it can never become executable code.

# ---- escaping helpers (also used by script-<name>.R) ----------------------

#' Deparse an R value to one line of code (the base of the escaping helpers).
#'
#' @param x Value to write as code.
#' @return One string of R code.
#' @noRd
script_dep <- function(x) paste(deparse(x, width.cutoff = 500L), collapse = "")
#' Code for one string literal, escaped.
#'
#' @param x Value to write as code.
#' @return One string of R code.
#' @noRd
script_str <- function(x) script_dep(as.character(x)[[1L]])
#' Code for a character vector literal, escaped.
#'
#' @param x Value to write as code.
#' @return One string of R code.
#' @noRd
script_chr <- function(x) script_dep(as.character(x))
#' Code for a numeric vector literal.
#'
#' @param x Value to write as code.
#' @return One string of R code.
#' @noRd
script_num <- function(x) script_dep(as.numeric(x))
#' Code for `TRUE` or `FALSE`.
#'
#' @param x Value to write as code.
#' @return One string of R code.
#' @noRd
script_lgl <- function(x) if (isTRUE(x)) "TRUE" else "FALSE"

# `data[["var"]]` and `data[c("a", "b")]`
script_col <- function(df, var) sprintf("%s[[%s]]", df, script_str(var))
#' Code selecting columns `vars` from data frame `df`.
#'
#' @param df Name of the data frame in the script.
#' @param vars Column names.
#' @return One string of R code.
#' @noRd
script_cols <- function(df, vars) sprintf("%s[%s]", df, script_chr(vars))

# A name quoted for use inside a formula.
script_bq <- function(x) paste0("`", gsub("([\\\\`])", "\\\\\\1", x), "`")

# Comment lines, wrapped, with line breaks of the text removed.
script_comment <- function(text, prefix = "# ", width = 78L) {
  text <- trimws(gsub("[\r\n]+", " ", as.character(text)))
  if (!nzchar(text)) return(trimws(prefix, "right"))
  strwrap(text, width = width, prefix = prefix)
}

# A heading banner: a rule, the title, a rule. "=" rules mark sections and
# chapters, "-" rules mark analyses. The code viewer of the app reads these.
script_banner <- function(title, char = "=", width = 78L) {
  rule <- paste0("# ", strrep(char, width - 2L))
  c(rule, paste0("# ", script_oneline(title)), rule)
}

# One-line version of a user string, safe inside a comment.
script_oneline <- function(x) trimws(gsub("[\r\n]+", " ", as.character(x)))

# File name the script reads the data from when it is not embedded.
script_data_file <- function(project) {
  base <- slugify(project@data_name)
  paste0(if (nzchar(base)) base else "data", ".csv")
}

# The user's note as comments, keeping its lines.
script_note <- function(text, label = "Note") {
  lines <- strsplit(trimws(paste(as.character(text), collapse = "\n")), "\r\n|\r|\n")[[1L]]
  if (!length(lines)) return(NULL)
  lines[[1L]] <- paste0(label, ": ", lines[[1L]])
  unlist(lapply(lines, script_comment), use.names = FALSE)
}

# ---- data and column types -------------------------------------------------

#' Is the data small enough to be embedded in the script (else it is read
#' from a CSV file next to it)?
#' @noRd
script_embeds_data <- function(project, embed_limit = 20000L) {
  nrow(project@data) * ncol(project@data) <= embed_limit
}

#' Lines that create `data` (embedded CSV, or read from a file when large).
#' @noRd
script_data_lines <- function(project, embed_limit = 20000L, embed = TRUE) {
  df <- project@data
  tmp <- tempfile(fileext = ".csv")
  on.exit(unlink(tmp), add = TRUE)
  utils::write.csv(df, tmp, row.names = FALSE, fileEncoding = "UTF-8")
  csv <- readLines(tmp, encoding = "UTF-8", warn = FALSE)
  if (embed && script_embeds_data(project, embed_limit)) {
    text <- paste(csv, collapse = "\n")
    dashes <- "-"
    while (grepl(paste0(")", dashes, "\""), text, fixed = TRUE)) dashes <- paste0(dashes, "-")
    c(script_banner("SECTION: Data"),
      sprintf("# The data set is embedded below (%s rows, %d columns).",
              format(nrow(df), big.mark = ","), ncol(df)),
      sprintf("data <- read.csv(text = r\"%s(%s)%s\",", dashes, text, dashes),
      "                 check.names = FALSE, stringsAsFactors = FALSE)")
  } else {
    c(script_banner("SECTION: Data"),
      "# The data set is read from a file. Keep that .csv next to this script",
      sprintf("# (it is in the saved project folder; %s rows, %d columns).",
              format(nrow(df), big.mark = ","), ncol(df)),
      sprintf("data <- read.csv(%s, check.names = FALSE, stringsAsFactors = FALSE,",
              script_str(script_data_file(project))),
      "                 fileEncoding = \"UTF-8\")")
  }
}

#' Lines that give `data` the column types used in STATS Studio.
#' @param raw The imported data (as in the project), `typed` after apply_types().
#' @noRd
script_type_lines <- function(raw, typed) {
  out <- character()
  for (nm in names(typed)) {
    x <- typed[[nm]]
    r <- raw[[nm]]
    col <- script_col("data", nm)
    if (is.factor(x)) {
      default <- levels(factor(if (is.factor(r)) as.character(r) else r))
      out <- c(out, if (identical(levels(x), default)) {
        sprintf("%s <- factor(%s)", col, col)
      } else {
        sprintf("%s <- factor(%s, levels = %s)", col, col, script_chr(levels(x)))
      })
    } else if (is.numeric(x) && !is.numeric(r)) {
      out <- c(out, sprintf("%s <- as.numeric(%s)", col, col))
    }
  }
  if (length(out)) c(script_banner("SECTION: Column types", "-"), out) else character()
}

# ---- row filters -----------------------------------------------------------

# Logical expression (as code) for one condition; NA never matches.
script_condition <- function(cond, df, data_name) {
  x <- script_col(data_name, cond@column)
  numeric_col <- is.numeric(df[[cond@column]]) && !is.factor(df[[cond@column]])
  v <- cond@value
  val <- function(i = 1L) if (numeric_col) script_num(v[[i]]) else script_str(v[[i]])
  vals <- function() if (numeric_col) script_num(v) else script_chr(v)
  xx <- if (numeric_col) x else sprintf("as.character(%s)", x)
  code <- switch(cond@op,
    "==" = sprintf("(%s == %s) %%in%% TRUE", xx, val()),
    "!=" = sprintf("(%s != %s) %%in%% TRUE", xx, val()),
    "<" = , "<=" = , ">" = , ">=" = sprintf("(%s %s %s) %%in%% TRUE", x, cond@op, script_num(v[[1L]])),
    "in" = sprintf("%s %%in%% %s", xx, vals()),
    "not_in" = sprintf("!(%s %%in%% %s)", xx, vals()),
    "is_na" = sprintf("is.na(%s)", x),
    "not_na" = sprintf("!is.na(%s)", x))
  code
}

#' Lines that create the chapter's data frame `name` from `data`.
#' @noRd
script_filter_lines <- function(filter, df, name) {
  if (!length(filter@conditions)) return(sprintf("%s <- data", name))
  conds <- vapply(filter@conditions, script_condition, character(1), df = df, data_name = "data")
  glue <- if (filter@combine == "and") " &" else " |"
  keep <- paste0("keep <- ", paste0("(", conds, ")", collapse = paste0(glue, "\n        ")))
  c(script_comment(paste("Subset:", describe_filter(filter))),
    keep,
    sprintf("%s <- data[keep, , drop = FALSE]", name),
    sprintf("%s[] <- lapply(%s, function(x) if (is.factor(x)) droplevels(x) else x)", name, name),
    sprintf("rownames(%s) <- NULL", name))
}

# ---- assembling ------------------------------------------------------------

#' Build the R script of a project.
#'
#' @param cache Optional result cache (see `new_result_cache()`).
#' @param part `"all"`: one self-contained script (data embedded when small);
#'   `"data"`: the script that reads the source file, types and prepares the
#'   data and saves it as `data.RData`; `"analysis"`: the script that loads
#'   `data.RData` and runs the chapters (the two parts of the project folder).
#' @return One string. Items that cannot be computed, and analyses without a
#'   script generator, appear as comments.
#' @noRd
build_script <- function(project, cache = NULL, now = Sys.time(), part = c("all", "data", "analysis")) {
  part <- match.arg(part)
  base <- project_data(project)
  out <- c(script_header_lines(project, base, now, part), "")
  if (part == "analysis") {
    out <- c(out, script_load_lines(project))
  } else {
    out <- c(out,
      script_data_lines(project, embed = part == "all"), "",
      script_type_lines(project@data, apply_types(project@data, project@overrides)), "",
      script_prep_lines(project), if (length(project@steps)) "")
    if (part == "data") {
      out <- c(out, script_banner("SECTION: Save the prepared data"),
               "# 2_analysis.R loads this file.",
               "save(data, file = \"data.RData\")", "", "# End of script")
    }
  }
  if (part != "data") out <- c(out, script_note(project@intro, "Introduction"), script_chapter_lines(project, base, cache))
  if (part != "data") {
    closing <- script_note(project@closing, "Closing remarks")
    out <- c(out, "", script_banner("SECTION: End of script"), closing, if (length(closing)) "",
             "# End of script")
  }
  text <- paste0(paste(out, collapse = "\n"), "\n")
  parsed <- tryCatch(parse(text = text, keep.source = FALSE), error = function(e) e)
  if (inherits(parsed, "error")) {
    stop("The R script could not be generated: ", conditionMessage(parsed), call. = FALSE)
  }
  text
}

# Comment header of a script (what it is, how to run it).
script_header_lines <- function(project, base, now, part) {
  what <- switch(part,
    all = "Analysis script for the STATS Studio project:",
    data = "Step 1 (data) of the analysis, STATS Studio project:",
    analysis = "Step 2 (analysis) of the analysis, STATS Studio project:")
  how <- switch(part,
    all = c("# Run it top to bottom, or one section at a time. Layout: Data, then",
            "# (optional) data preparation, then each chapter with its analyses."),
    data = c("# Reads the source data file, sets the column types and applies the data",
             "# preparation steps, then saves the result as data.RData (object `data`).",
             "# Run it with the project folder as the working directory."),
    analysis = c("# Loads data.RData (made by 1_data.R) and runs each chapter with its analyses.",
                 "# Run it with the project folder as the working directory, top to bottom",
                 "# or one section at a time."))
  c(script_comment(paste(what, project@name), "# "),
    script_comment(sprintf("Data: %s (%s rows x %d columns). Generated %s.", project@data_name,
                           format(nrow(base), big.mark = ","), ncol(base), format(now, "%Y-%m-%d %H:%M")), "# "),
    "#",
    "# Uses base R only (stats, graphics, utils). Statistical results match the app;",
    "# plots are simplified base-graphics versions of the figures in the app.",
    how)
}

# The analysis script's data section: load the prepared data.
script_load_lines <- function(project) {
  steps <- if (length(project@steps)) {
    c("# Data preparation applied in 1_data.R, in this order:",
      unlist(lapply(seq_along(project@steps), function(i) {
        script_comment(sprintf("%d. %s", i, describe_step(project@steps[[i]])), "#   ")
      }), use.names = FALSE))
  }
  c(script_banner("SECTION: Data"),
    "# The prepared data (made by 1_data.R) is stored in data.RData as `data`.",
    steps,
    "load(\"data.RData\")", "")
}

# The chapters with their subsets and analyses.
script_chapter_lines <- function(project, base, cache) {
  out <- character()
  counter <- 0L
  for (i in seq_along(project@chapters)) {
    ch <- project@chapters[[i]]
    name <- sprintf("chapter_%d", i)
    cd <- chapter_data(project, ch, base)
    out <- c(out, "",
             script_banner(sprintf("CHAPTER %d: %s", i, script_oneline(ch@title))),
             if (length(cd$problems) || cd$n_kept == 0L) {
               script_comment(paste("This chapter is skipped:", if (length(cd$problems)) {
                 paste(cd$problems, collapse = " ") } else "its filter leaves no rows."))
             } else script_filter_lines(ch@filter, base, name))
    if (length(cd$problems) || cd$n_kept == 0L) next

    for (j in seq_along(ch@items)) {
      it <- ch@items[[j]]
      if (it@type == "note") {
        out <- c(out, "", script_note(it@text, if (nzchar(it@title)) {
          paste0("Note (", script_oneline(it@title), ")")
        } else "Note"))
        next
      }
      analysis <- get_analysis(it@analysis_id)
      title <- if (nzchar(it@title)) it@title else if (is.null(analysis)) it@analysis_id else analysis@title
      out <- c(out, "", script_banner(sprintf("ANALYSIS %d.%d: %s", i, j, script_oneline(title)), "-"),
               script_note(it@text))
      res <- resolve_item(project, ch@id, it@id, cache, base = base)
      if (res$status != "ok") {
        out <- c(out, script_comment(paste("Not included, it could not be computed:",
                                           paste(res$problems, collapse = " "))))
        next
      }
      counter <- counter + 1L
      id <- sprintf("r%d", counter)
      code <- analysis@script(cd$data, name, id, it@roles, it@opts)
      if (is.null(code)) {
        out <- c(out, script_comment("An R script is not available for this analysis yet."))
        next
      }
      out <- c(out,
               if (length(res$result@methods)) {
                 script_comment(paste("Methods:", paste(res$result@methods, collapse = " ")))
               },
               code)
    }
  }
  out
}

#' Write the R script of a project to `path` (UTF-8).
#' @noRd
write_script <- function(project, path, cache = NULL, part = "all") {
  writeLines(enc2utf8(build_script(project, cache, part = part)), path, useBytes = TRUE)
  invisible(path)
}

#' Write the project's data as CSV (what the script reads when not embedded).
#' @noRd
write_data_csv <- function(project, path) {
  utils::write.csv(project@data, path, row.names = FALSE, fileEncoding = "UTF-8")
  invisible(path)
}
