context("test-reconstruct_stan_output")

test_that("stan_flat_names follows Stan's column-major order", {
  expect_identical(stan_flat_names("mu", integer(0)), "mu")
  expect_identical(stan_flat_names("theta", 3L), paste0("theta[", 1:3, "]"))
  expect_identical(
    stan_flat_names("A", c(2L, 3L)),
    c("A[1,1]", "A[2,1]", "A[1,2]", "A[2,2]", "A[1,3]", "A[2,3]")
  )
})

test_that("reconstruct_stan_output gives back the stored draws", {
  skip_on_cran()
  skip_if_not_installed("rstan")
  pdb_test <- pdb_local()
  po <- posterior("eight_schools-eight_schools_centered", pdb_test)
  rp <- reference_posterior_draws(po)
  stored <- posterior::subset_draws(posterior::as_draws_df(rp), chain = 1, iteration = 1:3)

  rebuilt <- reconstruct_stan_output(stored, po)

  expect_s3_class(rebuilt, "draws_df")
  expect_identical(posterior::variables(rebuilt), posterior::variables(stored))
  expect_equal(
    unclass(posterior::as_draws_matrix(rebuilt)),
    unclass(posterior::as_draws_matrix(stored))
  )
})
