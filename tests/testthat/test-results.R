# The tables below are committed, so these run without the browsing data.
manuscript <- readLines(project_file("ms", "main.tex"), warn = FALSE) |>
  stringr::str_remove("(?<!\\\\)%.*$") |>
  paste(collapse = "\n")
macros <- stringr::str_match(
  readLines(project_file("tabs", "numbers.tex")), "newcommand\\{\\\\([A-Za-z]+)\\}\\{(.*)\\}$"
)
macros <- macros[!is.na(macros[, 1]), ]
read_macro <- function(name) {
  as.numeric(stringr::str_remove_all(macros[macros[, 2] == name, 3], "[^0-9.]"))
}

test_that("counts of people and visits add up", {
  expect_equal(read_macro("NoBrowsing") + read_macro("Browsers"), 1200)
  expect_equal(read_macro("NoParty") + read_macro("WithParty"), 1200)
  # The paper says in words that eight visitors have no recorded time.
  expect_equal(read_macro("Consumers") - read_macro("TimedConsumers"), 8)
  expect_equal(read_macro("ConsumerShare"), round(100 * read_macro("Consumers") / read_macro("Browsers"), 1))
  expect_lt(read_macro("TimedPartisanVisits"), read_macro("PartisanVisits"))
})

test_that("the manuscript uses every number and exactly the saved tables and figures", {
  is_used <- purrr::map_lgl(macros[, 2], \(name) {
    stringr::str_detect(manuscript, paste0("\\\\", name, "\\{\\}"))
  })
  expect_equal(macros[!is_used, 2], character())
  tables <- stringr::str_match_all(manuscript, "\\\\input\\{\\.\\./tabs/([^}]+)\\}")[[1]][, 2]
  figures <- stringr::str_match_all(manuscript, "\\{figs/([^}]+)\\}")[[1]][, 2]
  expect_setequal(paste0(tables, ".tex"), list.files(project_file("tabs"), "tex$"))
  expect_setequal(figures, list.files(project_file("figs"), "pdf$"))
})

test_that("GitHub pages show every saved PNG and no other", {
  text <- c(
    readLines(project_file("README.Rmd"), warn = FALSE),
    readLines(project_file("docs", "robustness.Rmd"), warn = FALSE)
  )
  shown <- stats::na.omit(stringr::str_match(text, "figs/([a-z_]+\\.png)")[, 2])
  expect_setequal(shown, list.files(project_file("figs"), "png$"))
})

test_that("comparison tables have their p-values", {
  # gtsummary prints a message and leaves the column empty when a test fails.
  tables <- c("consumption_by_party", "consumption_by_party_medians", "characteristics_by_party")
  purrr::walk(tables, \(name) {
    text <- readLines(project_file("tabs", paste0(name, ".tex")))
    expect_match(text, "& *(\\$<\\$|<|>)?[01]\\.[0-9]{2,3} *(&|\\\\)", all = FALSE, label = name)
  })
})
