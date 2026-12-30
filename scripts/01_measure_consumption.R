# 01_measure_consumption.R
# Add up each person's use of pornographic sites, by each classification.
# Output: data/consumption.parquet, one row per person and classifier

pages <- read_pages()
respondents <- arrow::read_parquet(upstream_file("respondents.parquet")) |> code_covariates()

is_adult <- is_adult_page(pages$category, pages$private_domain, read_false_positives())
is_categorized <- !is.na(pages$category)
by_domain <- purrr::map(read_adult_domains(), \(domains) {
  measure_consumption(pages, pages$private_domain %in% domains)
})

consumption <- c(
  list(
    yougov = measure_consumption(pages, is_adult),
    yougov_categorized = measure_consumption(pages[is_categorized, ], is_adult[is_categorized])
  ),
  by_domain
) |>
  # People without browsing stay, with missing consumption.
  purrr::map(\(measured) {
    dplyr::left_join(respondents, measured, by = "caseid", relationship = "one-to-one")
  }) |>
  purrr::list_rbind(names_to = "classifier")
stopifnot(all(consumption$time_pct >= 0 & consumption$time_pct <= 100, na.rm = TRUE))
arrow::write_parquet(consumption, consumption_file)

consumption |>
  dplyr::summarize(people = sum(!is.na(visits)), consumers = sum(is_consumer, na.rm = TRUE), .by = classifier) |>
  purrr::pwalk(\(classifier, people, consumers) {
    cli::cli_inform("{classifier}: {consumers} of {people} people visited a pornographic site")
  })
