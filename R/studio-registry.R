# ==== Analysis registry ====
# The single list of analyses; classes are in studio-contract.R.

#' All analyses shown in the app, in display order.
#'
#' To add an analysis create `calc-*.R`, `plot-*.R`, `analysis-*.R` and add
#' its constructor here. Nothing else needs to change.
#' @return A list of `Analysis` objects.
#' @noRd
analysis_registry <- function() {
  list(
    analysis_descriptives(),
    analysis_tests(),
    analysis_anova(),
    analysis_regression(),
    analysis_clustering(),
    analysis_visualisation()
  )
}

#' Look up an analysis by id.
#'
#' @param id Analysis id.
#' @return An `Analysis`, or `NULL`.
#' @noRd
#' What the user wants to know: the categories the analysis picker filters by.
#'
#' @return Named list: id -> `list(label =, hint =)`, in display order.
#' @noRd
analysis_categories <- function() {
  list(
    describe  = list(label = "Describe", hint = "Summarise variables: averages, spread, frequencies."),
    compare   = list(label = "Compare groups", hint = "Do averages or proportions differ between groups?"),
    relate    = list(label = "Find relationships", hint = "How are variables associated, and can one predict another?"),
    discover  = list(label = "Discover groups", hint = "Let the data suggest groups of similar observations."),
    visualise = list(label = "Visualise", hint = "Draw the data, with no test or model.")
  )
}

get_analysis <- function(id) {
  for (a in analysis_registry()) if (a@id == id) return(a)
  NULL
}
