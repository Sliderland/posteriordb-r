context("test-posterior-dimension-names")

test_that("posterior_dimension_names returns base names, not indexed names", {
  # simplex[3] theta has 2 unconstrained coordinates; matrix[3, 2] A has 6.
  dims <- list(theta = 2L, A = 6L, sigma = 1L)
  expect_identical(posterior_dimension_names(dims), c("theta", "A", "sigma"))
})

test_that("posterior_dimension_names rejects shapes and empty lists", {
  expect_error(posterior_dimension_names(list(A = c(3L, 2L))))
  expect_error(posterior_dimension_names(list(theta = 0L)))
  expect_error(posterior_dimension_names(list()))
  expect_error(posterior_dimension_names(list(2L)))
})

test_that("base names select every element of a variable", {
  draws <- posterior::as_draws_list(posterior::example_draws())
  # theta has 8 columns in the draws, whatever its unconstrained count is.
  keep <- posterior_dimension_names(list(mu = 1L, theta = 8L))
  kept <- posterior::variables(subset(draws, variable = keep, regex = FALSE))
  expect_identical(kept, c("mu", paste0("theta[", 1:8, "]")))
})
