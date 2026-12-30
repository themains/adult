test_that("each page is one visit, and false positives are not pornography", {
  pages <- tibble::tibble(
    caseid = c(1, 1, 1, 2),
    category = c("Adult", "Entertainment, Adult", "News", NA),
    private_domain = c("a.test", "joke.test", "news.test", NA),
    seconds = c(1800, 60, 1800, 10)
  )
  is_adult <- is_adult_page(pages$category, pages$private_domain, "joke.test")
  expect_identical(is_adult, c(TRUE, FALSE, FALSE, FALSE))

  measured <- measure_consumption(pages, is_adult)
  expect_equal(measured$visits, c(1, 0))
  expect_equal(measured$visits_pct, c(100 / 3, 0))
  expect_equal(measured$hours, c(0.5, 0))
  expect_equal(measured$time_pct, c(100 * 1800 / 3660, 0))
  expect_equal(measured$is_consumer, c(TRUE, FALSE))
})

test_that("demographics follow the YouGov codebook", {
  coded <- code_covariates(tibble::tibble(
    birthyr = 1980, educ = 1:6, region = factor(c("South", NA, "West", "West", "West", "West")),
    party = c("Democrat", "Republican", "Independent", NA, "Democrat", "Democrat")
  ))
  expect_equal(unique(coded$age), 42)
  # Code 4 is a two-year degree, 5 a four-year degree and 6 postgraduate.
  expect_equal(as.character(coded$education), c(
    "No HS", "HS", "Some college or 2-year degree", "Some college or 2-year degree", "College", "College"
  ))
  expect_equal(coded$is_republican, c(0, 1, NA, NA, 0, 0))
  expect_equal(as.character(coded$region[2]), "Not recorded")
})

test_that("sites without a recorded domain are left out", {
  pages <- tibble::tibble(
    caseid = 1:3, category = "Adult", private_domain = c("a.test", "a.test", NA), seconds = c(3600, 0, 5)
  )
  expect_equal(count_sites(pages)$visits, 2)
  expect_equal(measure_site_minutes(pages)$minutes, c(60, 0))
})
