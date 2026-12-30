
<!-- Written by scripts/06_readme.R from README.Rmd; do not edit README.md. -->

## Holier Than Thou? No Large Partisan Gaps in the Consumption of Pornography Online

![retractions](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/themains/adult/main/.github/badges/retraction_status.json)


Consumption of pornography has been blamed for a variety of societal ills, including the rise in misogyny, sex crimes, and the coarsening of the culture. Using passively collected browsing data from YouGov, we investigate how much pornography Americans consume online. We find that there is a sharp positive skew in the consumption of pornography, with a small number of users consuming lots of pornography and most consuming small amounts. Only about 32 percent of respondents consumed pornography online during the month-long observation period. Among respondents with positive time recorded on pornographic sites, the median was about 22 minutes and the 95th percentile was about 10 hours. Lastly, in line with previous research (MacInnis and Hodson, 2015; Edelman, 2009), which was based on aggregated data, we find that Republicans consume slightly more pornography online than Democrats. Adjusting for immutable characteristics like age and gender makes the differences go away.

```tex
@article{sood2024holier,
  author       = {Sood, Gaurav and Shen, Lucas},
  title        = {Holier Than Thou? No Large Partisan Gaps in the Consumption of Pornography Online},
  journal      = {Journal of Quantitative Description: Digital Media},
  volume       = {4},
  year         = {2024},
  month        = {April},
  doi          = {10.51685/jqd.2024.011},
  url          = {https://doi.org/10.51685/jqd.2024.011}
}
```

### Key Results

A month of browsing (June 2022) by 1,135 people. A visit is one page in the RealityMine web export.


|Party      | People| Visited a pornographic site (%)| Median minutes, if any| 95th percentile hours, if any|
|:----------|------:|-------------------------------:|----------------------:|-----------------------------:|
|Democrat   |    501|                            31.5|                   13.9|                           6.9|
|Republican |    333|                            29.4|                   40.8|                          12.4|

The figures show Republicans minus Democrats at each quantile, with 95% confidence intervals.

**Hours on pornographic sites**

<p align="center"><img width="55%" src="./figs/gaps_hours.png" alt="Partisan gap in hours at each quantile"></p>

**Percentage of time on pornographic sites**

<p align="center"><img width="55%" src="./figs/gaps_time_pct.png" alt="Partisan gap in the percentage of time at each quantile"></p>

The [robustness checks](docs/robustness.md) repeat the comparisons with other classifiers, samples, adjustments and standard errors, including those not in the paper.

### Data

* [YouGov browsing data on Harvard Dataverse](https://dataverse.harvard.edu/dataset.xhtml?persistentId=doi:10.7910/DVN/VIV4TS)
* [`data/yougov_domain_categories.csv`](data/yougov_domain_categories.csv): YouGov's categories for each domain, which the paper's main measure uses
* [`data/false_positives_list.csv`](data/false_positives_list.csv): domains in YouGov's "Adult" category that do not mainly carry pornography, checked by hand
* [`data/piedomains_classification.csv.gz`](data/piedomains_classification.csv.gz): predictions from [piedomains](https://github.com/themains/piedomains)
* [`data/vt_domain_categories.csv`](data/vt_domain_categories.csv): categories from Forcepoint, Bitdefender, alphaMountain and others, through [VirusTotal](https://www.virustotal.com/)

### Reproduce

1. Build the browsing tables with [yougovbrowsing](https://github.com/themains/yougovbrowsing), cloned beside this repository. To keep them elsewhere, set `YOUGOV_BROWSING_DATA` to their folder.
2. Run `make restore`, then `make paper`.

`Rscript scripts/99_run_all.R` runs the numbered scripts in `scripts/`; adding stage numbers, such as `2 3`, runs only those. Functions are in `R/`. The manuscript is [`ms/main.tex`](ms/main.tex), and `make manuscript` compiles it from the saved [tables](tabs/) and [figures](figs/).

### Authors

Lucas Shen and Gaurav Sood
