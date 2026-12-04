#' Infer a posterior's dimensions from its Stan model
#'
#' @details
#' Compiles the model with the posterior's data, without sampling, and counts
#' the unconstrained coordinates of each variable in the Stan `parameters`
#' block. A `simplex[K]` gives `K - 1` and a `matrix[2, 3]` gives `6`.
#' Variables with no unconstrained coordinates (such as `simplex[1]`) are
#' left out. The counts add up to [rstan::get_num_upars()].
#'
#' @param po a [pdb_posterior] object.
#' @return a named list of counts, in the order of the `parameters` block.
#' @export
infer_posterior_dimensions <- function(po) {
  fit <- compile_posterior(po)
  flat <- fit@.MISC$stan_fit_instance$unconstrained_param_names(FALSE, FALSE)
  variable <- sub("\\..*$", "", flat)
  counts <- table(factor(variable, levels = unique(variable)))
  stopifnot(sum(counts) == rstan::get_num_upars(fit))
  as.list(stats::setNames(as.integer(counts), names(counts)))
}

#' Check that a posterior's dimensions match its Stan model
#'
#' @param po a [pdb_posterior] object.
#' @return `po`, invisibly. An error lists every variable that differs.
#' @export
check_posterior_dimensions <- function(po) {
  checkmate::assert_class(po, "pdb_posterior")
  stored <- po$dimensions
  inferred <- infer_posterior_dimensions(po)
  variables <- union(names(inferred), names(stored))
  problems <- character(0)
  for (name in variables) {
    stored_value <- if (is.null(stored[[name]])) "missing" else paste(unlist(stored[[name]]), collapse = ",")
    inferred_value <- if (is.null(inferred[[name]])) "not in the parameters block" else as.character(inferred[[name]])
    if (!identical(stored_value, inferred_value)) {
      problems <- c(problems, paste0("'", name, "': stored ", stored_value, ", model gives ", inferred_value))
    }
  }
  if (length(problems) > 0) {
    stop("The dimensions of '", po$name, "' don't match its Stan model:\n",
         paste0("- ", problems, collapse = "\n"), call. = FALSE)
  }
  invisible(po)
}
