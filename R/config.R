project_root <- rprojroot::find_root(rprojroot::has_file("DESCRIPTION"))
project_file <- function(...) file.path(project_root, ...)

# Tables built once, for every paper that uses the panel, by
# https://github.com/themains/yougovbrowsing
upstream_dir <- Sys.getenv(
  "YOUGOV_BROWSING_DATA",
  file.path(dirname(project_root), "yougovbrowsing", "data")
)
upstream_file <- function(...) file.path(upstream_dir, "restricted", ...)

consumption_file <- project_file("data", "consumption.parquet")

# Ways to decide which pages are pornography. `yougov` is the paper's main one;
# `yougov_categorized` also leaves out pages without a YouGov category.
classifier_labels <- c(
  yougov = "YouGov",
  yougov_categorized = "YouGov, categorized pages only",
  piedomains = "piedomains",
  forcepoint = "Forcepoint ThreatSeeker",
  bitdefender = "Bitdefender",
  alphamountain = "alphaMountain"
)
outcome_labels <- c(
  hours = "Hours on pornographic sites",
  time_pct = "Percentage of time on pornographic sites",
  visits = "Visits to pornographic sites",
  visits_pct = "Percentage of visits to pornographic sites"
)
party_colors <- c(Democrat = "#08519C", Republican = "#CB181D", Independent = "grey55")
