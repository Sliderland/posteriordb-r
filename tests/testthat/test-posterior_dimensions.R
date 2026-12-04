context("test-posterior_dimensions")

test_that("infer_posterior_dimensions counts unconstrained coordinates", {
  skip_on_cran()
  skip_if_not_installed("rstan")
  pdb_test <- pdb_local()
  po <- posterior("hmm_example-hmm_example", pdb_test)

  # theta1 and theta2 are simplex[2], so each has one unconstrained coordinate.
  expect_identical(
    infer_posterior_dimensions(po),
    list(theta1 = 1L, theta2 = 1L, mu = 2L)
  )

  po$dimensions <- list(theta1 = 1L, theta2 = 1L, mu = 2L)
  expect_invisible(check_posterior_dimensions(po))

  po$dimensions <- list(theta1 = 2L, theta2 = 1L, mu = 2L, mu_sum = 1L)
  expect_error(check_posterior_dimensions(po), "'theta1': stored 2, model gives 1")
  expect_error(check_posterior_dimensions(po), "'mu_sum': stored 1, model gives not in the parameters block")
})
