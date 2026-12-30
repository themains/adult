# The first level of each factor is the reference group.
covariates <- c("gender", "education", "age", "age_squared", "race", "region")
quantiles <- seq(0.05, 0.95, 0.05)

fit_mean_gap <- function(outcome, terms, data) {
  fixest::feols(stats::reformulate(terms, outcome), data = data, vcov = "HC3", notes = FALSE)
}

#' Partisan gap at one quantile, as modelsummary reads it
fit_quantile_gap <- function(outcome, terms, data, tau) {
  # Two-thirds of people have no consumption, so low quantiles have many equally
  # good solutions. rq() warns of that and returns one of them.
  fit <- suppressWarnings(
    quantreg::rq(stats::reformulate(terms, outcome), data = data, tau = tau),
    classes = "warning"
  )
  df <- nrow(fit$x) - ncol(fit$x)
  estimates <- tibble::enframe(stats::coef(fit), "term", "estimate") |>
    dplyr::mutate(
      std.error = sqrt(diag(quantile_vcov(fit))),
      conf.low = estimate - stats::qt(0.975, df) * std.error,
      conf.high = estimate + stats::qt(0.975, df) * std.error,
      p.value = 2 * stats::pt(-abs(estimate / std.error), df)
    )
  structure(
    list(tidy = as.data.frame(estimates), glance = data.frame(nobs = nrow(fit$x))),
    class = "modelsummary_list"
  )
}

# The paper's standard errors: Greene (2008, p. 407), as in Stata 12 and Python's
# statsmodels. They use one density of the residuals at zero for everyone.
# summary(fit, se = "ker") in quantreg estimates a density for each person, which
# would change every published standard error; docs/robustness.md compares them.
quantile_vcov <- function(fit) {
  tau <- fit$tau
  residual <- as.numeric(fit$residuals)
  n <- length(residual)
  bandwidth <- quantreg::bandwidth.rq(tau, n, hs = TRUE)
  spread <- min(sqrt(mean((fit$y - mean(fit$y))^2)), stats::IQR(residual) / 1.34)
  width <- spread * (stats::qnorm(tau + bandwidth) - stats::qnorm(tau - bandwidth))
  scaled <- residual / width
  density <- sum(0.75 * (1 - scaled^2) * (abs(scaled) <= 1)) / (n * width)
  bread <- solve(crossprod(fit$x))
  weight <- dplyr::if_else(residual > 0, tau, 1 - tau) / density
  bread %*% crossprod(fit$x * weight) %*% bread
}

#' The average gap, then the gap at every quantile
fit_gaps <- function(outcome, data, adjustment = NULL) {
  terms <- c("is_republican", adjustment)
  models <- c(
    list(fit_mean_gap(outcome, terms, data)),
    purrr::map(quantiles, \(tau) fit_quantile_gap(outcome, terms, data, tau))
  )
  purrr::set_names(models, c("OLS", paste0("p", 100 * quantiles)))
}

time_windows <- c("4am--8am", "8am--12pm", "12pm--4pm", "4pm--8pm", "8pm--12am", "12am--4am")

#' Visits by Democrats and Republicans, with the time window of each
code_visit_times <- function(adult_pages, partisans) {
  adult_pages |>
    dplyr::inner_join(
      dplyr::select(partisans, caseid, is_republican, dplyr::all_of(covariates)),
      by = "caseid", relationship = "many-to-one"
    ) |>
    dplyr::mutate(
      # The first window starts at 4am.
      window = time_windows[((hour - 4) %% 24) %/% 4 + 1],
      weekday = weekdays(as.Date(substr(started_at_local, 1, 10))),
      minutes = seconds / 60
    )
}

#' Share of viewing time in each window: Republicans minus Democrats
fit_time_gaps <- function(visits, adjustment = NULL) {
  purrr::set_names(time_windows) |>
    purrr::map(\(chosen) {
      fixest::feols(
        stats::reformulate(c("is_republican", adjustment), "is_in_window"),
        data = dplyr::mutate(visits, is_in_window = as.numeric(window == chosen)),
        weights = ~minutes, cluster = ~caseid, notes = FALSE
      )
    })
}

#' The Republican coefficient at every quantile, for figures
tidy_gaps <- function(outcome, data, adjustment = NULL) {
  fit_gaps(outcome, data, adjustment)[-1] |>
    purrr::map("tidy") |>
    purrr::list_rbind(names_to = "quantile") |>
    dplyr::filter(term == "is_republican") |>
    dplyr::mutate(quantile = quantiles)
}

#' Partisan gaps after giving Democrats the Republicans' mix of covariates
#'
#' Each Democrat is weighted by the odds that a person like them is Republican.
#' The gap then compares whole distributions. A quantile regression with
#' covariates instead compares people who share covariates.
fit_reweighted_gaps <- function(outcome, data, taus) {
  # A few resamples predict party perfectly for a small group.
  odds <- suppressWarnings(
    stats::glm(stats::reformulate(covariates, "is_republican"), stats::binomial, data)
  ) |>
    stats::predict() |>
    exp()
  data$weight <- dplyr::if_else(data$is_republican == 1, 1, odds)
  purrr::map_dbl(taus, \(tau) {
    formula <- stats::reformulate("is_republican", outcome)
    suppressWarnings(quantreg::rq(formula, tau, data, weights = weight))$coefficients[["is_republican"]]
  })
}
