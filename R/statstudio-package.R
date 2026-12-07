#' @keywords internal
"_PACKAGE"

#' @import shiny
#' @importFrom S7 new_class new_object S7_object
#'   class_character class_function class_list class_logical class_any
NULL

#' Register the S7 methods when the package loads.
#'
#' @param libname,pkgname Set by R.
#' @return `NULL` invisibly.
#' @noRd
.onLoad <- function(libname, pkgname) {
  S7::methods_register()
}
