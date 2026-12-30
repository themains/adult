table_file <- function(name) project_file("tabs", paste0(name, ".tex"))

write_table <- function(data, name, digits = 1, header = names(data), columns = NULL, n_text = 1, rows = NULL) {
  data <- dplyr::mutate(data, dplyr::across(
    dplyr::where(is.double),
    \(x) scales::number(x, accuracy = 10^-digits, big.mark = ",")
  ))
  table <- kableExtra::kbl(
    data,
    format = "latex", booktabs = TRUE, linesep = "", format.args = list(big.mark = ","),
    align = c(rep("l", n_text), rep("r", ncol(data) - n_text)), col.names = header
  )
  if (!is.null(rows)) table <- kableExtra::pack_rows(table, index = rows)
  if (!is.null(columns)) table <- kableExtra::add_header_above(table, columns)
  writeLines(table, table_file(name))
}

#' Percentiles of one outcome
#'
#' @param groups Named list of logical vectors, one column each. `NA` is out;
#'   `TRUE` is everyone.
tabulate_percentiles <- function(data, outcome, groups, probs = c(seq(0, 0.9, 0.1), 0.95)) {
  purrr::map(groups, \(is_member) {
    stats::quantile(data[[outcome]][is_member %in% TRUE], probs, names = FALSE)
  }) |>
    tibble::as_tibble() |>
    dplyr::mutate(percentile = paste0("p", 100 * probs), .before = 1)
}

write_percentiles <- function(data, name, unit, digits = 1) {
  is_single <- ncol(data) == 2
  write_table(
    data, name,
    digits = digits,
    header = c("", if (is_single) unit else names(data)[-1]),
    columns = if (!is_single) purrr::set_names(c(1, ncol(data) - 1), c(" ", unit))
  )
}

# Compare two groups ----------------------------------------------------------

#' Everyone beside two groups, with a test and standardized difference
#'
#' Welch t tests for means, Kruskal-Wallis for medians, chi-squared for shares.
compare_groups <- function(data, by, labels, center = c("mean", "median")) {
  center <- match.arg(center)
  cells <- c(mean = "{mean} ({sd})", median = "{median} [{p25}, {p75}]")[[center]]
  test <- c(mean = "t.test", median = "kruskal.test")[[center]]
  summarize_columns <- function(data, by = NULL) {
    gtsummary::tbl_summary(
      data,
      by = dplyr::all_of(by), include = dplyr::all_of(names(labels)),
      label = as.list(labels), missing = "no",
      type = dplyr::where(is.numeric) ~ "continuous",
      statistic = list(gtsummary::all_continuous() ~ cells, gtsummary::all_categorical() ~ "{n} ({p})"),
      digits = list(gtsummary::all_continuous() ~ 1, gtsummary::all_categorical() ~ c(0, 1))
    )
  }
  in_groups <- dplyr::filter(data, !is.na(.data[[by]]))
  tables <- list(
    summarize_columns(data) |>
      gtsummary::add_n(statistic = "{N_miss}", col_label = "Missing") |>
      gtsummary::modify_header(stat_0 = "Total"),
    summarize_columns(in_groups, by) |>
      gtsummary::add_p(
        test = list(gtsummary::all_continuous() ~ test, gtsummary::all_categorical() ~ "chisq.test"),
        pvalue_fun = gtsummary::label_style_pvalue(digits = 3)
      ) |>
      gtsummary::modify_header(gtsummary::all_stat_cols() ~ "{level}", p.value = "P-value")
  )
  if (center == "mean") {
    # gtsummary puts a test or a standardized difference in one table, not both.
    tables[[3]] <- summarize_columns(in_groups, by) |>
      gtsummary::add_difference(
        test = gtsummary::everything() ~ "smd",
        estimate_fun = gtsummary::everything() ~ \(x) scales::number(abs(x), 0.001)
      ) |>
      gtsummary::modify_column_hide(c(gtsummary::all_stat_cols(), dplyr::any_of("conf.low"))) |>
      gtsummary::modify_header(estimate = "SMD")
  }
  gtsummary::tbl_merge(tables, tab_spanner = FALSE) |>
    gtsummary::modify_header(label = "") |>
    gtsummary::remove_footnote_header() |>
    gtsummary::remove_abbreviation()
}

write_comparison <- function(comparison, name) {
  comparison |>
    gtsummary::as_kable_extra(format = "latex", booktabs = TRUE, linesep = "") |>
    writeLines(table_file(name))
}

# Models ---------------------------------------------------------------------

term_labels <- c(
  is_republican = "Republican",
  genderFemale = "Female",
  educationHS = "Educ (HS)",
  `educationSome college or 2-year degree` = "Educ (some coll. or 2-yr.)",
  educationCollege = "Educ (coll. grad.)",
  age = "Age",
  age_squared = "Age$^2$",
  raceBlack = "Race (Black)",
  raceHispanic = "Race (Hispanic)",
  raceAsian = "Race (Asian)",
  raceOther = "Race (Other)",
  regionMidwest = "Region (MW)",
  regionSouth = "Region (South)",
  regionWest = "Region (West)",
  `(Intercept)` = "Constant"
)

write_models <- function(models, name, digits = 2, stars = c("*" = 0.1, "**" = 0.05, "***" = 0.01)) {
  # A plain tabular with $-$ for minus, to sit inside the manuscript's floats.
  withr::local_options(
    modelsummary_factory_latex_tabular = "kableExtra",
    modelsummary_format_numeric_latex = "mathmode"
  )
  modelsummary::modelsummary(
    models,
    output = "latex_tabular", fmt = digits, stars = stars, escape = FALSE,
    coef_map = term_labels, gof_map = list(list(raw = "nobs", clean = "Observations", fmt = "%d"))
  ) |>
    writeLines(table_file(name))
}

write_macros <- function(values) {
  stopifnot(!anyDuplicated(names(values)), all(stringr::str_detect(names(values), "^[A-Za-z]+$")))
  lines <- paste0("\\newcommand{\\", names(values), "}{", values, "}")
  writeLines(c("% Written by scripts/04_numbers.R; do not edit.", lines), table_file("numbers"))
}
