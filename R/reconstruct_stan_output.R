#' Rebuild the full Stan output from parameter draws
#'
#' @details
#' Only the variables in the Stan `parameters` block need to be stored in
#' reference draws. Every other output can be recomputed from them: each draw
#' is passed through [rstan::unconstrain_pars()] and then
#' [rstan::constrain_pars()], which returns the parameters, transformed
#' parameters and generated quantities.
#'
#' Transformed parameters are recovered exactly. Generated quantities that use
#' a random number generator get new random values, so they will not match
#' the values from the original run.
#'
#' @param draws a [posterior::draws] object (such as
#'   [pdb_reference_posterior_draws]) with draws of every variable in the
#'   Stan `parameters` block.
#' @param po a [pdb_posterior] object.
#'
#' @return a [posterior::draws_df] with every Stan output except `lp__`.
#' @export
reconstruct_stan_output <- function(draws, po) {
  checkmate::assert_class(po, "pdb_posterior")
  draws <- posterior::as_draws_df(draws)
  values_matrix <- unclass(posterior::as_draws_matrix(draws))
  fit <- compile_posterior(po)
  parameter_names <- stan_parameter_names(fit)
  par_dims <- fit@par_dims

  rows <- lapply(seq_len(posterior::ndraws(draws)), function(i) {
    values <- lapply(parameter_names, function(name) {
      columns <- stan_flat_names(name, par_dims[[name]])
      missing_columns <- setdiff(columns, colnames(values_matrix))
      if (length(missing_columns) > 0) {
        stop("The draws have no column '", missing_columns[1], "'.", call. = FALSE)
      }
      value <- values_matrix[i, columns]
      if (length(par_dims[[name]]) > 1) value <- array(value, dim = par_dims[[name]])
      value
    })
    names(values) <- parameter_names
    output <- rstan::constrain_pars(fit, rstan::unconstrain_pars(fit, values))
    flat <- lapply(names(output), function(name) {
      stats::setNames(as.vector(output[[name]]), stan_flat_names(name, par_dims[[name]]))
    })
    unlist(flat)
  })

  output <- as.data.frame(do.call(rbind, rows), check.names = FALSE)
  output$.chain <- draws$.chain
  output$.iteration <- draws$.iteration
  posterior::as_draws_df(output)
}

#' Compile the Stan model of a posterior without sampling
#' @param po a [pdb_posterior] object.
#' @noRd
compile_posterior <- function(po) {
  checkmate::assert_class(po, "pdb_posterior")
  suppressWarnings(utils::capture.output(
    fit <- run_stan(po, stan_args = list(chains = 0, refresh = 0))
  ))
  fit
}

#' Names of the variables in the Stan `parameters` block
#' @param fit a [rstan::stanfit] from [compile_posterior()].
#' @noRd
stan_parameter_names <- function(fit) {
  flat <- fit@.MISC$stan_fit_instance$constrained_param_names(FALSE, FALSE)
  names_in_fit <- names(fit@par_dims)
  names_in_fit[names_in_fit %in% sub("\\..*$", "", flat)]
}

#' Stan's flat names for a variable, in Stan's (column-major) order
#'
#' For example `A[1,1]`, `A[2,1]`, `A[1,2]`, ... for a 2 x 3 matrix `A`.
#' @param name a variable name.
#' @param dims the variable's dimensions, as in `stanfit@par_dims`.
#' @noRd
stan_flat_names <- function(name, dims) {
  if (length(dims) == 0) return(name)
  index <- expand.grid(lapply(dims, seq_len))
  paste0(name, "[", do.call(paste, c(index, sep = ",")), "]")
}
