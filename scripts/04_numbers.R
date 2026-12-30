# 04_numbers.R
# Compute the numbers that the text cites and no table reports.
# Output: tabs/numbers.tex, one LaTeX macro per number

people <- read_consumption()
browsers <- dplyr::filter(people, !is.na(visits))
partisans <- dplyr::filter(browsers, !is.na(is_republican))
categorized <- read_consumption("yougov_categorized")
pages <- read_pages()
adult_pages <- read_adult_pages()
visits <- code_visit_times(adult_pages, partisans)
site_minutes <- measure_site_minutes(adult_pages)

fixed <- \(x, digits = 1) scales::number(unname(x), 10^-digits, big.mark = ",")
percent <- \(x, digits = 1) paste0(fixed(100 * mean(x), digits), "\\%")
p_value <- \(x, digits) sub("^0", "", fixed(x, digits))

# 1. Sites ---

adult_sites <- count_sites(adult_pages) |> dplyr::arrange(dplyr::desc(visits))
other_sites <- pages |>
  dplyr::filter(!is.na(category), !has_category(category, "adult")) |>
  count_sites()
adult_cutoff <- stats::quantile(adult_sites$visits, 0.99)
site_means <- tapply(site_minutes$minutes, site_minutes$site, mean)
domains <- unique(stats::na.omit(pages$private_domain))
coverage <- readr::read_csv(project_file("data", "vt_domain_categories.csv"), col_types = readr::cols(.default = "c")) |>
  dplyr::filter(domain %in% domains)

# 2. Partisan comparisons ---

compare_distributions <- function(outcome) {
  used <- dplyr::filter(partisans, .data[[outcome]] > 0)
  stats::ks.test(stats::reformulate("is_republican", outcome), data = used, exact = TRUE)$p.value
}

# 3. Time of day ---

early <- dplyr::filter(visits, is_republican == 1, hour == 6)

# 4. Write ---

# The text states these in words.
stopifnot(
  sum(adult_sites$visits > adult_cutoff) == 10,
  sum(browsers$is_consumer & browsers$hours == 0) == 8,
  names(which.max(table(adult_pages$hour))) == "23"
)

write_macros(c(
  NoBrowsing = sum(is.na(people$visits)),
  NoParty = sum(is.na(people$party)),
  WithParty = fixed(sum(!is.na(people$party)), 0),
  PartisanShare = percent(stats::na.omit(people$party) != "Independent", 0),
  IndependentShare = percent(stats::na.omit(people$party) == "Independent", 0),
  CategorizedVisits = percent(!is.na(pages$category), 0),
  VisitedDomains = fixed(length(domains), 0),
  ForcepointDomains = fixed(sum(!is.na(coverage$forcepoint_threatseeker)), 0),
  BitdefenderDomains = fixed(sum(!is.na(coverage$bitdefender)), 0),
  AlphamountainDomains = fixed(sum(!is.na(coverage$alphamountain_ai)), 0),
  OtherSiteCutoff = fixed(stats::quantile(other_sites$visits, 0.99), 0),
  AdultSiteCutoff = fixed(adult_cutoff, 0),
  TopSiteHours = fixed(adult_sites$hours[1], 0),
  TopSiteMinutes = fixed(60 * adult_sites$hours[1] / sum(browsers$is_consumer), 0),
  TopTenMinutes = fixed(site_means[["Top 10"]], 0),
  OtherMinutes = fixed(site_means[["Others"]], 0),
  TopTenRatio = fixed(site_means[["Top 10"]] / site_means[["Others"]], 0),
  PeopleSites = fixed(nrow(site_minutes), 0),
  Abstainers = percent(!browsers$is_consumer, 0),
  Browsers = fixed(nrow(browsers), 0),
  Consumers = sum(browsers$is_consumer),
  ConsumerShare = percent(browsers$is_consumer),
  TimedConsumers = sum(browsers$hours > 0),
  MedianMinutes = fixed(60 * stats::median(browsers$hours[browsers$hours > 0]), 0),
  HeavyMinutesPerDay = fixed(60 * stats::quantile(browsers$hours[browsers$hours > 0], 0.95) / 30, 0),
  Partisans = nrow(partisans),
  HoursDistributionP = p_value(compare_distributions("hours"), 3),
  TimeDistributionP = p_value(compare_distributions("time_pct"), 3),
  CategorizedBrowsers = fixed(sum(!is.na(categorized$visits)), 0),
  AdultVisits = fixed(nrow(adult_pages), 0),
  BusiestHourShare = percent(adult_pages$hour == 23),
  PartisanVisits = fixed(nrow(visits), 0),
  PartisanVisitors = dplyr::n_distinct(visits$caseid),
  TimedPartisanVisits = fixed(sum(visits$seconds > 0), 0),
  EarlyHeaviestShare = percent(early$caseid == names(which.max(table(early$caseid))), 0)
))
