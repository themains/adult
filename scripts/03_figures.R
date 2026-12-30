# 03_figures.R
# Draw the manuscript's figures into figs/.

people <- read_consumption()
partisans <- dplyr::filter(people, !is.na(visits), !is.na(is_republican))
categorized <- read_consumption("yougov_categorized")
pages <- read_pages()
adult_pages <- read_adult_pages()
set.seed(2022)

# 1. Most-visited sites (fig:top25_*) ---

pages |>
  dplyr::filter(!is.na(category), !has_category(category, "adult")) |>
  count_sites() |>
  plot_top_sites("YouGov") |>
  save_figure("top_other_sites", width = 9, height = 6)
adult_sites <- count_sites(adult_pages)
save_figure(plot_top_sites(adult_sites, "YouGov"), "top_adult_sites", width = 9, height = 6)

adult_domains <- read_adult_domains()
labels <- c(piedomains = "Pornography", forcepoint = "Sex", bitdefender = "Porn", alphamountain = "Pornography")
purrr::iwalk(adult_domains, \(domains, classifier) {
  pages |>
    dplyr::filter(private_domain %in% domains) |>
    dplyr::mutate(category = labels[[classifier]]) |>
    count_sites() |>
    plot_top_sites(classifier_labels[[classifier]], show_99th_percentile = FALSE) |>
    save_figure(paste0("top_adult_sites_", classifier), width = 9, height = 6)
})

# 2. Concentration on the top ten sites (fig:concentration_porn_consumption) ---

plot <- adult_pages |>
  measure_site_minutes() |>
  ggplot2::ggplot(ggplot2::aes(forcats::fct_relevel(site, "Top 10"), minutes)) +
  bars_with_intervals(width = 0.5) +
  ggplot2::labs(x = "Pornographic sites", y = "Minutes per visitor and site") +
  theme_paper()
save_figure(plot, "top_ten_concentration", width = 4)

# 3. Deciles (fig:distribution_*) ---

browsers <- dplyr::filter(people, !is.na(visits))
categorized_browsers <- dplyr::filter(categorized, !is.na(visits))
decile_figures <- list(
  hours_by_decile = plot_deciles(browsers, "hours", "Hours on pornographic sites"),
  other_hours_by_decile = plot_deciles(browsers, "other_hours", "Hours on all other sites"),
  categorized_hours_by_decile = plot_deciles(categorized_browsers, "hours", "Hours on pornographic sites"),
  categorized_other_hours_by_decile = plot_deciles(categorized_browsers, "other_hours", "Hours on all other sites"),
  visits_by_decile = dplyr::filter(people, is_consumer) |> plot_deciles("visits", outcome_labels[["visits"]]),
  visits_pct_by_decile = dplyr::filter(people, is_consumer) |>
    plot_deciles("visits_pct", "Percentage of visits\nto pornographic sites")
)
purrr::iwalk(decile_figures, \(plot, name) save_figure(plot, name, width = 4.5, height = 3.6))

# 4. Leisure (fig:tu_prop_entertainment-*) ---

leisure <- dplyr::left_join(browsers, measure_leisure(pages), by = "caseid", relationship = "one-to-one")
pairs <- tidyr::expand_grid(
  x = c(hours = "all pornographic sites", adult_only = "sites in the \u201cAdult\u201d category alone") |>
    tibble::enframe("x", "x_label"),
  y = c("entertainment", "shopping")
) |>
  tidyr::unpack(x)
purrr::pwalk(pairs, \(x, x_label, y) {
  smooth_leisure(leisure, x, y) |>
    plot_leisure(paste("Hours on", x_label), paste("Hours on", y, "sites")) |>
    save_figure(paste0(if (x == "hours") "adult" else x, "_", y), width = 4.5, height = 3.6)
})

# 5. Partisan gaps (fig:quantile_regression_*) ---

axis_labels <- c(
  hours = "Republicans minus Democrats (hours)",
  time_pct = "Republicans minus Democrats (% of time)",
  visits = "Republicans minus Democrats (visits)",
  visits_pct = "Republicans minus Democrats (% of visits)"
)
draw_gaps <- function(data, outcome, name, formats = "pdf") {
  save_figure(plot_gaps(tidy_gaps(outcome, data), axis_labels[[outcome]]), name, 5.5, 3.8, formats)
  save_figure(
    plot_gaps(tidy_gaps(outcome, data, covariates), axis_labels[[outcome]]),
    paste0(name, "_adjusted"), 5.5, 3.8
  )
}
for (outcome in names(outcome_labels)) {
  # The README shows these two.
  formats <- if (outcome %in% c("hours", "time_pct")) c("pdf", "png") else "pdf"
  draw_gaps(partisans, outcome, paste0("gaps_", outcome), formats)
}
draw_gaps(dplyr::filter(categorized, !is.na(is_republican)), "time_pct", "categorized_gaps_time_pct")
for (classifier in names(adult_domains)) {
  draw_gaps(
    read_consumption(classifier) |> dplyr::filter(!is.na(visits), !is.na(is_republican)),
    "hours", paste0("gaps_hours_", classifier)
  )
}

# 6. Any consumption (fig:consume_porn_yes_no) ---

plot <- partisans |>
  dplyr::mutate(party = forcats::fct_drop(party)) |>
  ggplot2::ggplot(ggplot2::aes(party, as.numeric(is_consumer))) +
  bars_with_intervals(width = 0.5) +
  ggplot2::scale_x_discrete(labels = \(party) {
    sprintf("%ss\n(N = %d)", party, table(partisans$party)[party])
  }) +
  ggplot2::scale_y_continuous(labels = scales::percent) +
  ggplot2::labs(x = NULL, y = "Share who visited\na pornographic site") +
  theme_paper()
save_figure(plot, "any_consumption_by_party", width = 4.5, height = 3.6)

# 7. Time of day (fig:time-of-day-*) ---

plot <- ggplot2::ggplot(adult_pages, ggplot2::aes(hour, y = ggplot2::after_stat(count / sum(count)))) +
  ggplot2::geom_bar(fill = "grey60", width = 0.9) +
  hour_axis() +
  ggplot2::scale_y_continuous(labels = scales::percent) +
  ggplot2::labs(x = "Hour the visit started", y = "Share of visits") +
  theme_paper()
save_figure(plot, "visits_by_hour")

visits <- code_visit_times(adult_pages, partisans) |>
  dplyr::mutate(party = dplyr::if_else(is_republican == 1, "Republican", "Democrat"))
plot <- dplyr::count(visits, party, hour) |>
  dplyr::mutate(share = n / sum(n), .by = party) |>
  ggplot2::ggplot(ggplot2::aes(hour, share, color = party)) +
  ggplot2::geom_line(linewidth = 0.7) +
  ggplot2::geom_point(size = 1.5) +
  ggplot2::scale_color_manual(values = party_colors) +
  hour_axis() +
  ggplot2::scale_y_continuous(labels = scales::percent, limits = c(0, NA)) +
  ggplot2::labs(x = "Hour the visit started", y = "Share of the party's visits", color = NULL) +
  theme_paper()
save_figure(plot, "visits_by_hour_and_party")

time_gaps <- list(Unadjusted = fit_time_gaps(visits), Adjusted = fit_time_gaps(visits, c(covariates, "weekday"))) |>
  purrr::map(\(models) {
    purrr::map(models, \(model) {
      interval <- stats::confint(model)["is_republican", ]
      tibble::tibble(estimate = stats::coef(model)[["is_republican"]], lower = interval[[1]], upper = interval[[2]])
    }) |>
      purrr::list_rbind(names_to = "window")
  }) |>
  purrr::list_rbind(names_to = "model") |>
  dplyr::mutate(
    window = forcats::fct_inorder(stringr::str_replace(window, "--", "\u2013")),
    model = forcats::fct_inorder(model)
  )
plot <- ggplot2::ggplot(time_gaps, ggplot2::aes(window, 100 * estimate, color = model)) +
  ggplot2::geom_hline(yintercept = 0, color = "grey60", linewidth = 0.3) +
  ggplot2::geom_pointrange(
    ggplot2::aes(ymin = 100 * lower, ymax = 100 * upper),
    position = ggplot2::position_dodge(0.4), size = 0.4
  ) +
  ggplot2::scale_color_manual(values = c(Unadjusted = "grey55", Adjusted = "#08519C")) +
  ggplot2::labs(x = NULL, y = "Republicans minus Democrats\n(percentage points of viewing time)", color = NULL) +
  theme_paper()
save_figure(plot, "time_of_day_gaps")
