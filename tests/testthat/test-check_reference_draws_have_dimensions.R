context("test-check_reference_draws_have_dimensions")

test_that("reference draws must hold every variable in the dimensions", {
  pdb_test <- pdb_local()
  po <- posterior("eight_schools-eight_schools_noncentered", pdb_test)
  rp <- reference_posterior_draws(po)

  # The stored draws have theta[1], ..., theta[8], mu and tau.
  po$dimensions <- list(theta = 8L, mu = 1L, tau = 1L)
  expect_true(check_reference_draws_have_dimensions(po, rp))

  # theta_trans is the model's parameter, but it is not in the stored draws.
  po$dimensions <- list(theta_trans = 8L, mu = 1L, tau = 1L)
  expect_error(check_reference_draws_have_dimensions(po, rp), "have no draws of: theta_trans")
})
