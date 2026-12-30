test_that("quantile standard errors match statsmodels", {
  # From the statsmodels documentation's median regression of food expenditure:
  # https://www.statsmodels.org/stable/examples/notebooks/generated/quantile_regression.html
  data("engel", package = "quantreg", envir = environment())
  fit <- quantreg::rq(foodexp ~ income, data = engel, tau = 0.5)
  expect_equal(unname(stats::coef(fit)), c(81.4823, 0.5602), tolerance = 1e-4)
  expect_equal(unname(sqrt(diag(quantile_vcov(fit)))), c(14.634, 0.013), tolerance = 0.02)
})

test_that("time windows start at 4 am", {
  people <- tibble::tibble(
    caseid = 1, is_republican = 1, gender = "Male", education = "HS", age = 40,
    age_squared = 1600, race = "White", region = "South"
  )
  pages <- tibble::tibble(
    caseid = 1, hour = c(3L, 4L, 7L, 8L, 23L, 0L), seconds = 60, started_at_local = "2022-06-01 00:00:00"
  )
  expect_equal(code_visit_times(pages, people)$window, c(
    "12am--4am", "4am--8am", "4am--8am", "8am--12pm", "8pm--12am", "12am--4am"
  ))
})

test_that("reweighting removes a gap that comes only from who is in each party", {
  set.seed(1)
  n <- 2000
  people <- tibble::tibble(
    is_republican = rep(0:1, each = n / 2),
    gender = c(rep(c("Male", "Female"), c(200, 800)), rep(c("Male", "Female"), c(800, 200))),
    education = sample(c("HS", "College"), n, TRUE), age = sample(20:80, n, TRUE), age_squared = age^2,
    race = sample(c("White", "Black"), n, TRUE), region = sample(c("South", "West"), n, TRUE),
    hours = dplyr::if_else(gender == "Male", 5, 0)
  )
  # Two values make many medians equally good, and rq() warns of that.
  unadjusted <- suppressWarnings(quantreg::rq(hours ~ is_republican, data = people, tau = 0.5))
  expect_equal(stats::coef(unadjusted)[["is_republican"]], 5)
  expect_equal(fit_reweighted_gaps("hours", people, 0.5), 0)
})
