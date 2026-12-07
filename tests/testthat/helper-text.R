# The visible text of some HTML, with tags removed and whitespace squeezed, so a
# test can match "60 rows" however the tags around the number are laid out.
html_text <- function(x) {
  trimws(gsub("\\s+", " ", gsub("<[^>]+>", " ", paste(as.character(x), collapse = " "))))
}
