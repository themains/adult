#' Each domain's category in every VirusTotal source. Some columns are nearly
#' empty, so their types are given and not guessed.
read_virustotal <- function() {
  readr::read_csv(project_file("data", "vt_domain_categories.csv"), col_types = readr::cols(.default = "c"))
}

#' Domains that each outside classifier calls pornography
read_adult_domains <- function() {
  virustotal <- read_virustotal()
  piedomains <- readr::read_csv(project_file("data", "piedomains_classification.csv.gz"), show_col_types = FALSE)
  list(
    piedomains = piedomains$private_domain[piedomains$pred_label %in% "porn" & piedomains$label_prob >= 0.033],
    forcepoint = virustotal$domain[virustotal$forcepoint_threatseeker %in% "sex"],
    bitdefender = virustotal$domain[virustotal$bitdefender %in% "porn"],
    alphamountain = virustotal$domain[virustotal$alphamountain_ai %in% "Pornography"]
  )
}

read_false_positives <- function() {
  readr::read_csv(project_file("data", "false_positives_list.csv"), show_col_types = FALSE)[["flagged as FP"]]
}

#' Is a page pornography, by YouGov's categories?
#'
#' The authors visited the top few hundred "Adult" domains by hand.
#' `false_positives` are those that do not mainly carry pornography.
is_adult_page <- function(category, private_domain, false_positives) {
  has_category(category, "adult") & !private_domain %in% false_positives
}

has_category <- function(category, word) {
  names <- unique(category)
  is_match <- stringr::str_detect(names, stringr::regex(word, ignore_case = TRUE))
  dplyr::coalesce(is_match[match(category, names)], FALSE)
}

#' Each person's use of pornographic and other sites
#'
#' @param pages One row per page, with `caseid` and `seconds`.
#' @param is_adult Whether each page is pornography.
measure_consumption <- function(pages, is_adult) {
  pages |>
    dplyr::mutate(is_adult = is_adult) |>
    dplyr::summarize(
      visits = sum(is_adult),
      visits_pct = 100 * mean(is_adult),
      hours = sum(seconds[is_adult]) / 3600,
      other_hours = sum(seconds[!is_adult]) / 3600,
      .by = caseid
    ) |>
    dplyr::mutate(
      time_pct = 100 * hours / (hours + other_hours),
      is_consumer = visits > 0
    )
}

#' Demographics as the paper codes them
code_covariates <- function(respondents) {
  education_labels <- c(
    "No HS", "HS", rep("Some college or 2-year degree", 2), rep("College", 2)
  )
  respondents |>
    dplyr::mutate(
      age = 2022 - birthyr,
      age_squared = age^2,
      education = factor(education_labels[educ], unique(education_labels)),
      # Eight people have no recorded region. The models keep them as a group.
      region = forcats::fct_na_value_to_level(region, "Not recorded"),
      is_republican = dplyr::if_else(party == "Independent", NA, as.numeric(party == "Republican"))
    )
}

read_consumption <- function(which = "yougov") {
  arrow::read_parquet(consumption_file) |>
    dplyr::filter(classifier == which)
}

read_pages <- function() arrow::read_parquet(upstream_file("pages.parquet"))

read_adult_pages <- function() {
  read_pages() |>
    dplyr::filter(is_adult_page(category, private_domain, read_false_positives())) |>
    dplyr::mutate(hour = as.integer(substr(started_at_local, 12, 13)))
}

consumption_labels <- c(
  consumed = "Consumed pornography", minutes = "Minutes", time_pct = "% of time",
  visits = "Visits", visits_pct = "% of visits"
)
characteristic_labels <- c(
  party_7 = "Party (7-point)", vote_2020 = "2020 presidential vote", age = "Age",
  gender = "Gender", race = "Race", education = "Education", region = "Region"
)

#' Columns as the comparison tables show them
code_comparison <- function(people) {
  dplyr::mutate(
    people,
    minutes = 60 * hours,
    consumed = factor(is_consumer, c(FALSE, TRUE), c("No", "Yes")),
    partisan = factor(is_republican, 0:1, c("Democrats", "Republicans")),
    region = forcats::fct_recode(region, NULL = "Not recorded")
  )
}

split_by_party <- function(people) {
  list(Republicans = people$party == "Republican", Democrats = people$party == "Democrat")
}

#' Visits and hours by site. A site appears once for each of its categories.
count_sites <- function(pages) {
  pages |>
    dplyr::filter(!is.na(private_domain)) |>
    dplyr::summarize(
      visits = dplyr::n(), hours = sum(seconds) / 3600,
      .by = c(private_domain, category)
    )
}

#' Minutes each person spent on each site, and whether it is one of the ten
#' sites with the most time overall
measure_site_minutes <- function(adult_pages) {
  top_ten <- dplyr::slice_max(count_sites(adult_pages), hours, n = 10)$private_domain
  adult_pages |>
    dplyr::filter(!is.na(private_domain)) |>
    dplyr::summarize(minutes = sum(seconds) / 60, .by = c(caseid, private_domain)) |>
    dplyr::mutate(site = dplyr::if_else(private_domain %in% top_ten, "Top 10", "Others"))
}
