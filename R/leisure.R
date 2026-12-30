#' Hours each person spent on kinds of content, by YouGov's categories
#'
#' People who visited no site of a kind have a missing value for it.
measure_leisure <- function(pages) {
  is_adult <- has_category(pages$category, "adult")
  hours <- function(is_kind, name) {
    pages[is_kind, ] |>
      dplyr::summarize("{name}" := sum(seconds) / 3600, .by = caseid)
  }
  hours(has_category(pages$category, "entertainment") & !is_adult, "entertainment") |>
    dplyr::full_join(
      hours(has_category(pages$category, "shopping") & !is_adult, "shopping"),
      by = "caseid"
    ) |>
    dplyr::full_join(
      hours(
        pages$category %in% "Adult" & !pages$private_domain %in% read_false_positives(),
        "adult_only"
      ),
      by = "caseid"
    )
}

#' Smooth one kind of leisure against pornography
#'
#' Each axis stops at its 90th percentile. The robust smoother (ten iterations)
#' describes the typical person.
smooth_leisure <- function(data, x, y, replicates = 1000, span = 0.3) {
  limits <- purrr::map_dbl(data[c(x, y)], stats::quantile, 0.9, na.rm = TRUE)
  kept <- dplyr::filter(data, .data[[x]] <= limits[1], .data[[y]] <= limits[2])
  grid <- seq(min(kept[[x]]), max(kept[[x]]), length.out = 100)
  curve <- function(rows) {
    fit <- stats::lowess(kept[[x]][rows], kept[[y]][rows], f = span, iter = 10, delta = 0)
    stats::approx(fit$x, fit$y, xout = grid, ties = mean, rule = 2)$y
  }
  draws <- replicate(replicates, curve(sample.int(nrow(kept), replace = TRUE)))
  tibble::tibble(
    x = grid,
    estimate = curve(seq_len(nrow(kept))),
    lower = apply(draws, 1, stats::quantile, 0.025, na.rm = TRUE),
    upper = apply(draws, 1, stats::quantile, 0.975, na.rm = TRUE),
    y_limit = limits[2],
    n_people = nrow(kept)
  )
}
