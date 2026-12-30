# 06_readme.R
# Fill in the numbers in README.md from README.Rmd.

browsers <- read_consumption() |> dplyr::filter(!is.na(visits))
timed_hours <- browsers$hours[browsers$hours > 0]
knitr::opts_knit$set(root.dir = project_root)
knitr::knit(project_file("README.Rmd"), project_file("README.md"), quiet = TRUE, envir = environment())
