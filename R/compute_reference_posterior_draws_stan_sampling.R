#' Compute a Reference Posteriors for a reference posterior info object
#'
#' @param rpi a [reference_posterior_info] object.
#' @param pdb a [pdb] object.
#' @param include Names of extra variables to keep, such as transformed
#'   parameters or generated quantities. The variables named in the
#'   posterior's `dimensions` are always kept.
#'
#' @export
compute_reference_posterior_draws <- function(rpi, pdb = pdb_default(), include = NULL){
  checkmate::assert_class(pdb, "pdb")
  assert_reference_posterior_info(x = rpi)
  if(rpi$inference$method == "stan_sampling"){
    rp <- compute_reference_posterior_draws_stan_sampling(rpi, pdb, include = include)
  } else {
    stop("Currently not implemented")
  }
  rp
}

#' Compute a Reference Posteriors using Rstan
#'
#' @param rpi a [reference_posterior_info] object.
#' @param pdb a [pdb] object.
#' @inheritParams compute_reference_posterior_draws
#'
compute_reference_posterior_draws_stan_sampling <- function(rpi, pdb, include = NULL){
  checkmate::assert_class(pdb, "pdb")
  assert_reference_posterior_info(x = rpi)
  checkmate::assert_character(include, any.missing = FALSE, null.ok = TRUE)
  po <- posterior(rpi$name, pdb = pdb)
  pdn <- union(posterior_dimension_names(x = po$dimensions), include)

  # Add versions
  rpi$versions <- pdb_stan_sampling_versions()

  # Run Stan
  stan_object <- run_stan.pdb_posterior(po,
                          stan_args = rpi$inference$method_arguments)

  # Compute the diagnostics from the stan object and add it to the slot
  rpi$diagnostics <- compute_stan_sampling_diagnostics(x = stan_object, keep_dimensions = pdn)

  # Create rpd object
  rpd <- as.reference_posterior_draws(x = stan_object, info = rpi, pdb = pdb)

  # Subset to relevant parameters (that are used)
  rpd <- subset(rpd, variable = pdn)

  rpd
}




#' @rdname reference_posterior_draws
#' @export
as.reference_posterior_draws.stanfit <- function(x, info, pdb = pdb_default(), ...){
  checkmate::assert_class(info, "pdb_reference_posterior_info")
  draws <- posterior::as_draws_list(posterior::as_draws(x))
  as.reference_posterior_draws(draws, info = info, pdb = pdb)
}


#' Extract diagnostics
#'
#' @description
#' The function extracts and computes the relevant diagnostics
#'
#' @param x a [stanfit] object.
#' @param keep_dimensions base names of the variables to keep, such as
#'   `"theta"` for `theta[1]`, `theta[2]`, ...
#'
#' @keywords internal
#' @noRd
compute_stan_sampling_diagnostics <- function(x, keep_dimensions ){
  checkmate::assert_character(keep_dimensions)

  d <- list()
  pd <- posterior::as_draws(x)
  pds <- posterior::summarise_draws(pd)
  base_names <- sub("\\[.*$", "", pds$variable)
  checkmate::assert_subset(keep_dimensions, base_names)

  keep_idx <- base_names %in% keep_dimensions


  # diagnostic_information
  d$diagnostic_information <- list(names = pds$variable[keep_idx])

  # ndraws
  d$ndraws <- posterior::ndraws(pd)

  # nchains
  d$nchains <- posterior::nchains(pd)

  # ESS bulk
  d$effective_sample_size_bulk <- pds$ess_bulk[keep_idx]

  # ESS tail
  d$effective_sample_size_tail <- pds$ess_tail[keep_idx]

  # r_hat
  d$r_hat <- pds$rhat[keep_idx]

  # divergent_transitions
  hmc_params <- rstan::get_sampler_params(x, inc_warmup = FALSE)
  d$divergent_transitions <- unlist(lapply(hmc_params, function(x) sum(x[, "divergent__"])))

  # expected_fraction_of_missing_information
  d$expected_fraction_of_missing_information <- rstan::get_bfmi(x)

  d
}


#' Get the variable names from a posterior dimension list
#'
#' Each entry of the dimensions list is the number of unconstrained
#' coordinates of one variable in the Stan `parameters` block, so a
#' `simplex[K]` has `K - 1`. The counts are not used to build indexed names
#' such as `theta[1]`: draws are selected by these base names instead.
#'
#' @param x a dimensions slot from a [pdb_posterior]
posterior_dimension_names <- function(x){
  checkmate::assert_list(x, min.len = 1)
  checkmate::assert_named(x, type = "unique")
  for(i in seq_along(x)) checkmate::assert_int(x[[i]], lower = 1)
  names(x)
}

#' Extract relevant stan versions
pdb_stan_sampling_versions <- function(){
  M <- file.path(Sys.getenv("HOME"), ".R", ifelse(.Platform$OS.type == "windows", "Makevars.win", "Makevars"))
  Mfile <- if(file.exists(M)) paste(readLines(M), collapse = "\n") else "[Could not find Makevar file]"
  list(rstan_version = paste("rstan", utils::packageVersion("rstan")),
       r_Makevars = paste(Mfile, collapse = "\n"),
       r_version = R.version$version.string,
       r_session = paste(utils::capture.output(print(utils::sessionInfo())), collapse = "\n"))
}
