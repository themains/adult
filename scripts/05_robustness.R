# 05_robustness.R
# Repeat the partisan comparisons with other measures, samples and standard errors.
# Outputs: docs/robustness.md, figs/robustness_*

people <- read_consumption()
partisans <- dplyr::filter(people, !is.na(visits), !is.na(is_republican))
adult_pages <- read_adult_pages()
cell <- \(estimate, lower, upper) {
  sprintf("%s [%s, %s]", scales::number(estimate, 0.01), scales::number(lower, 0.01), scales::number(upper, 0.01))
}

outcomes <- c(hours = "Hours", time_pct = "% of time")

# 1. Standard errors for the gaps in the tail ---

error_types <- c(paper = "Paper", ker = "Person-by-person density", boot = "Bootstrap")
compare_errors <- function(outcome, tau, adjustment) {
  terms <- c("is_republican", adjustment)
  fit <- suppressWarnings(quantreg::rq(stats::reformulate(terms, outcome), data = partisans, tau = tau))
  errors <- c(
    paper = sqrt(quantile_vcov(fit)["is_republican", "is_republican"]),
    ker = summary(fit, se = "ker")$coefficients["is_republican", 2],
    boot = summary(fit, se = "boot", bsmethod = "xy", R = 2000)$coefficients["is_republican", 2]
  )
  tibble::tibble(estimate = stats::coef(fit)[["is_republican"]], type = error_types[names(errors)], error = errors)
}
set.seed(2022)
tail_errors <- tidyr::expand_grid(
  outcome = c("hours", "time_pct"), tau = c(0.85, 0.9, 0.95), is_adjusted = c(FALSE, TRUE)
) |>
  dplyr::mutate(result = purrr::pmap(list(outcome, tau, is_adjusted), \(outcome, tau, is_adjusted) {
    compare_errors(outcome, tau, if (is_adjusted) covariates)
  })) |>
  tidyr::unnest(result) |>
  tidyr::pivot_wider(names_from = type, values_from = error) |>
  dplyr::transmute(
    Outcome = outcomes[outcome], Quantile = paste0("p", 100 * tau),
    Adjusted = dplyr::if_else(is_adjusted, "Yes", "No"),
    Gap = estimate, Paper, `Person-by-person density`, Bootstrap
  )

# 2. Other measures and samples ---

read_partisans <- \(classifier) {
  read_consumption(classifier) |> dplyr::filter(!is.na(visits), !is.na(is_republican))
}
samples <- c(
  list(`Main measure` = partisans),
  purrr::set_names(names(classifier_labels)[-1], classifier_labels[-1]) |> purrr::map(read_partisans),
  list(
    `Counting people without browsing as zero` = people |>
      dplyr::filter(!is.na(is_republican)) |>
      tidyr::replace_na(list(hours = 0, time_pct = 0, visits = 0, visits_pct = 0, is_consumer = FALSE)),
    `Only people with recorded time` = dplyr::filter(partisans, hours > 0)
  )
)
any_consumption <- purrr::map(samples[names(samples) != "Only people with recorded time"], \(sample) {
  shares <- 100 * tapply(sample$is_consumer, sample$is_republican, mean)
  test <- stats::t.test(100 * is_consumer ~ I(1 - is_republican), data = sample)
  tibble::tibble(
    Democrats = shares[["0"]], Republicans = shares[["1"]],
    `Difference in points [95% interval]` = cell(
      Republicans - Democrats, test$conf.int[1], test$conf.int[2]
    )
  )
}) |>
  purrr::list_rbind(names_to = "Measure or sample")

gaps <- tidyr::expand_grid(sample = names(samples), outcome = names(outcomes), is_adjusted = c(FALSE, TRUE)) |>
  dplyr::mutate(gap = purrr::pmap(list(sample, outcome, is_adjusted), \(sample, outcome, is_adjusted) {
    tidy_gaps(outcome, samples[[sample]], if (is_adjusted) covariates)
  })) |>
  tidyr::unnest(gap) |>
  dplyr::mutate(
    sample = forcats::fct_inorder(sample),
    panel = forcats::fct_inorder(paste0(outcomes[outcome], dplyr::if_else(is_adjusted, ", adjusted", "")))
  )
plot <- plot_gaps(gaps, "Republicans minus Democrats") +
  ggplot2::facet_grid(
    ggplot2::vars(panel), ggplot2::vars(sample),
    scales = "free_y", labeller = ggplot2::label_wrap_gen(18)
  )
save_figure(plot, "robustness_gaps", width = 14, height = 8, formats = "png")
tail_gaps <- gaps |>
  dplyr::filter(quantile == quantiles[18]) |>
  dplyr::mutate(cell = cell(estimate, conf.low, conf.high)) |>
  tidyr::pivot_wider(id_cols = sample, names_from = panel, values_from = cell) |>
  dplyr::rename(`Measure or sample` = sample)

# 3. Adjusting in other ways, with bootstrap intervals ---

tail <- c(0.8, 0.85, 0.9, 0.95)
regression_gaps <- \(terms) {
  function(data) {
    formula <- stats::reformulate(c("is_republican", terms), "hours")
    purrr::map_dbl(tail, \(tau) {
      suppressWarnings(quantreg::rq(formula, tau, data))$coefficients[["is_republican"]]
    })
  }
}
timed <- dplyr::filter(partisans, hours > 0)
adjustments <- list(
  `Everyone, unadjusted` = list(data = partisans, fit = regression_gaps(NULL)),
  `Everyone, covariates in the regression (paper)` = list(data = partisans, fit = regression_gaps(covariates)),
  `Everyone, Democrats reweighted to match Republicans` = list(
    data = partisans, fit = \(data) fit_reweighted_gaps("hours", data, tail)
  ),
  `People with recorded time, unadjusted` = list(data = timed, fit = regression_gaps(NULL)),
  `People with recorded time, covariates in the regression` = list(data = timed, fit = regression_gaps(covariates))
)
adjusted_gaps <- purrr::map(adjustments, \(adjustment) {
  set.seed(2022)
  draws <- boot::boot(adjustment$data, \(data, rows) adjustment$fit(data[rows, ]), R = 1000)
  intervals <- apply(draws$t, 2, stats::quantile, c(0.025, 0.975))
  tibble::tibble(quantile = paste0("p", 100 * tail), cell = cell(draws$t0, intervals[1, ], intervals[2, ]))
}) |>
  purrr::list_rbind(names_to = "Gap in hours") |>
  tidyr::pivot_wider(names_from = quantile, values_from = cell)

# 4. Distributions by party ---

by_party <- people |>
  dplyr::filter(!is.na(party), visits > 0) |>
  tidyr::pivot_longer(dplyr::all_of(names(outcome_labels)), names_to = "outcome") |>
  dplyr::filter(value > 0) |>
  dplyr::reframe(percentile = 1:99, value = stats::quantile(value, 1:99 / 100), .by = c(party, outcome)) |>
  dplyr::mutate(outcome = forcats::fct_inorder(outcome_labels[outcome]))
plot <- ggplot2::ggplot(by_party, ggplot2::aes(percentile, value, color = party)) +
  ggplot2::geom_line(linewidth = 0.7) +
  ggplot2::facet_wrap(ggplot2::vars(outcome), scales = "free_y") +
  ggplot2::scale_color_manual(values = party_colors) +
  ggplot2::scale_y_log10(labels = scales::label_comma(drop0trailing = TRUE)) +
  ggplot2::labs(x = "Percentile of visitors", y = NULL, color = NULL) +
  theme_paper()
save_figure(plot, "robustness_distributions", width = 8, height = 6, formats = "png")

users <- dplyr::filter(people, hours > 0)
top_percentiles <- tabulate_percentiles(users, "hours", split_by_party(users), c(0.9, 0.95, 0.96, 0.97, 0.98, 0.99, 1)) |>
  dplyr::left_join(
    tabulate_percentiles(users, "time_pct", split_by_party(users), c(0.9, 0.95, 0.96, 0.97, 0.98, 0.99, 1)),
    by = "percentile", suffix = c(" (hours)", " (% of time)")
  )
visits_percentiles <- dplyr::left_join(
  tabulate_percentiles(dplyr::filter(people, is_consumer), "visits", list(Visits = TRUE)),
  tabulate_percentiles(dplyr::filter(people, is_consumer), "visits_pct", list(`% of visits` = TRUE)),
  by = "percentile"
)
piedomains_users <- read_consumption("piedomains") |> dplyr::filter(hours > 0)
piedomains_percentiles <- tabulate_percentiles(piedomains_users, "hours", split_by_party(piedomains_users)) |>
  dplyr::left_join(
    tabulate_percentiles(piedomains_users, "time_pct", split_by_party(piedomains_users)),
    by = "percentile", suffix = c(" (hours)", " (% of time)")
  )

# 5. Concentration by party ---

site_minutes <- measure_site_minutes(adult_pages) |>
  dplyr::inner_join(dplyr::select(partisans, caseid, party), by = "caseid")
ranked <- site_minutes |>
  dplyr::filter(sum(minutes) > 0, .by = caseid) |>
  dplyr::mutate(
    share = minutes / sum(minutes), rank = dplyr::min_rank(dplyr::desc(minutes)) |> rank(ties.method = "first"),
    .by = caseid
  ) |>
  dplyr::filter(rank <= 10) |>
  tidyr::complete(tidyr::nesting(caseid, party), rank = 1:10, fill = list(share = 0))
top_ten <- ggplot2::ggplot(site_minutes, ggplot2::aes(forcats::fct_relevel(site, "Top 10"), minutes)) +
  bars_with_intervals(width = 0.5) +
  ggplot2::facet_wrap(ggplot2::vars(party)) +
  ggplot2::labs(x = "Pornographic sites", y = "Minutes per visitor and site") +
  theme_paper()
favorites <- dplyr::summarize(ranked, share = mean(share), .by = c(party, rank)) |>
  ggplot2::ggplot(ggplot2::aes(rank, share, color = party)) +
  ggplot2::geom_line(linewidth = 0.7) +
  ggplot2::geom_point(size = 1.5) +
  ggplot2::scale_color_manual(values = party_colors) +
  ggplot2::scale_x_continuous(breaks = 1:10) +
  ggplot2::scale_y_continuous(labels = scales::percent) +
  ggplot2::labs(x = "A person's sites, by time spent", y = "Average share of time", color = NULL) +
  theme_paper()
save_figure(patchwork::wrap_plots(top_ten, favorites), "robustness_concentration", width = 9, height = 4, formats = "png")

# 6. People who visited pornographic sites, and those who did not ---

consumers <- compare_groups(
  code_comparison(people), "consumed",
  c(consumption_labels[-1], party = "Party", characteristic_labels)
)

# 7. States ---

state_names <- maps::state.fips |>
  dplyr::distinct(state_fips = fips, region = stringr::str_remove(polyname, ":.*"))
smallest_group <- 10
states <- people |>
  dplyr::summarize(
    n_people = sum(!is.na(visits)),
    `Percentage of time on\npornographic sites` = mean(time_pct, na.rm = TRUE),
    `Percentage of visits to\npornographic sites` = mean(visits_pct, na.rm = TRUE),
    `Party (1 = strong Democrat,\n7 = strong Republican)` = mean(party_7, na.rm = TRUE),
    .by = state_fips
  ) |>
  # An average of a few people would nearly give away one person's browsing.
  dplyr::filter(n_people >= smallest_group) |>
  dplyr::inner_join(state_names, by = "state_fips")
maps <- purrr::map(names(states)[3:5], \(measure) {
  ggplot2::map_data("state") |>
    dplyr::left_join(states, by = "region") |>
    ggplot2::ggplot(ggplot2::aes(long, lat, group = group, fill = .data[[measure]])) +
    ggplot2::geom_polygon(color = "white", linewidth = 0.2) +
    ggplot2::scale_fill_distiller(palette = "Blues", direction = 1, na.value = "grey90") +
    ggplot2::coord_quickmap() +
    ggplot2::labs(title = measure, fill = NULL) +
    ggplot2::theme_void(base_size = 10)
})
save_figure(patchwork::wrap_plots(maps, nrow = 1), "robustness_states", width = 12, height = 3, formats = "png")

knitr::opts_knit$set(root.dir = project_root)
knitr::knit(
  project_file("docs", "robustness.Rmd"), project_file("docs", "robustness.md"),
  quiet = TRUE, envir = environment()
)
