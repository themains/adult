# 02_tables.R
# Write the manuscript's tables to tabs/.

people <- read_consumption()
partisans <- dplyr::filter(people, !is.na(visits), !is.na(is_republican))
adult_pages <- read_adult_pages()

# 1. Hours by type of content (tab:top10cat_description) ---

pages <- read_pages() |> dplyr::filter(!is.na(category))
top_categories <- dplyr::count(pages, category, sort = TRUE) |>
  dplyr::mutate(percent = 100 * n / sum(n), n_so_far = cumsum(n), percent_so_far = cumsum(percent)) |>
  dplyr::slice_head(n = 10)
examples <- dplyr::semi_join(pages, top_categories, by = "category") |>
  dplyr::filter(!is.na(private_domain)) |>
  dplyr::count(category, private_domain, sort = TRUE) |>
  dplyr::summarize(examples = paste(head(private_domain, 3), collapse = ", "), .by = category)
# People who never visited a category spent zero hours on it.
hours <- pages |>
  dplyr::mutate(category = factor(category)) |>
  dplyr::summarize(hours = sum(seconds) / 3600, .by = c(caseid, category)) |>
  tidyr::complete(caseid, category, fill = list(hours = 0)) |>
  dplyr::semi_join(top_categories, by = "category") |>
  dplyr::reframe(
    Mean = mean(hours), SD = stats::sd(hours), Min = min(hours),
    tibble::as_tibble_row(
      stats::quantile(hours, c(.25, .5, .75, .9, .95)),
      .name_repair = \(x) paste0("p", stringr::str_remove(x, "%"))
    ),
    Max = max(hours),
    .by = category
  )
top_categories |>
  dplyr::left_join(examples, by = "category") |>
  dplyr::left_join(hours, by = "category") |>
  dplyr::relocate(examples, .after = category) |>
  write_table(
    "content_by_category",
    header = c("", "Examples", "Visits", "%", "Cumulative visits", "Cumulative %", names(hours)[-1]),
    columns = c(" " = 2, "Traffic" = 4, "Hours per person" = 9),
    n_text = 2
  )

# 2. Percentiles among people who used pornography ---

write_both <- function(users, outcome, name, unit) {
  tabulate_percentiles(users, outcome, list(all = TRUE)) |> write_percentiles(name, unit)
  tabulate_percentiles(users, outcome, split_by_party(users)) |>
    write_percentiles(paste0(name, "_by_party"), unit)
}
write_both(dplyr::filter(people, hours > 0), "hours", "hours_percentiles", "Hours")
write_both(dplyr::filter(people, time_pct > 0), "time_pct", "time_pct_percentiles", "% time")
write_both(
  read_consumption("yougov_categorized") |> dplyr::filter(time_pct > 0),
  "time_pct", "categorized_time_pct_percentiles", "% time"
)

visitors <- dplyr::filter(people, is_consumer)
tabulate_percentiles(visitors, "visits", split_by_party(visitors)) |>
  write_percentiles("visits_percentiles_by_party", "Visits", digits = 0)
tabulate_percentiles(visitors, "visits_pct", split_by_party(visitors)) |>
  write_percentiles("visits_pct_percentiles_by_party", "% visits")

# These two include the visitors with no recorded time.
is_partisan <- !is.na(visitors$is_republican)
by_partisanship <- c(split_by_party(visitors), list(
  Partisans = is_partisan,
  Independents = visitors$party == "Independent",
  `Independents/DK` = !is_partisan
))
tabulate_percentiles(visitors, "hours", by_partisanship) |>
  write_percentiles("hours_percentiles_by_partisanship", "Hours")
tabulate_percentiles(visitors, "time_pct", by_partisanship) |>
  write_percentiles("time_pct_percentiles_by_partisanship", "% time")

# 3. Democrats and Republicans compared (tab:characteristics_split_by_party) ---

compared <- code_comparison(people)
write_comparison(
  compare_groups(compared, "partisan", consumption_labels),
  "consumption_by_party"
)
write_comparison(
  compare_groups(compared, "partisan", consumption_labels[-1], "median"),
  "consumption_by_party_medians"
)
write_comparison(
  compare_groups(compared, "partisan", characteristic_labels),
  "characteristics_by_party"
)

# 4. Partisan gaps, on average and at each quantile (tab:quantile-estimates-*) ---

for (outcome in names(outcome_labels)) {
  write_models(fit_gaps(outcome, partisans), paste0("gaps_", outcome))
  write_models(fit_gaps(outcome, partisans, covariates), paste0("gaps_", outcome, "_adjusted"))
}

# 5. Time of day (tab:regtab_wls_visit_timing_4hrbins) ---

visits <- code_visit_times(adult_pages, partisans)
# Three stars mark significance at 0.01 after a Bonferroni correction for six tests.
stars <- c("*" = 0.05, "**" = 0.01, "***" = 0.01 / length(time_windows))
write_models(fit_time_gaps(visits), "time_of_day_gaps", digits = 3, stars = stars)
write_models(fit_time_gaps(visits, c(covariates, "weekday")), "time_of_day_gaps_adjusted", digits = 3, stars = stars)
