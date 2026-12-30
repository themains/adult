
<!-- Written by scripts/05_robustness.R from docs/robustness.Rmd; do not edit. -->

# Robustness checks

These checks repeat the paper's partisan comparisons with other measures, samples, adjustments and standard errors. Gaps are Republicans minus Democrats.

| Finding in the paper | Robustness |
|:--|:--|
| Similar shares of Democrats and Republicans visit pornographic sites | Holds for all 7 measures and samples |
| Republicans are higher in the far right tail | Same direction for every measure at the 90th percentile of hours; the bootstrap interval is wider than the paper's |
| Covariates in the regression bring the gap to zero | Holds for every measure of everyone. The gap stays when Democrats are reweighted to match Republicans, and is imprecise among people with recorded time |

## Who visits pornographic sites


|Measure or sample                        | Democrats| Republicans|Difference in points [95% interval] |
|:----------------------------------------|---------:|-----------:|:-----------------------------------|
|Main measure                             |      31.5|        29.4|-2.11 [-8.49, 4.28]                 |
|YouGov, categorized pages only           |      31.6|        29.4|-2.17 [-8.56, 4.22]                 |
|piedomains                               |      37.3|        33.9|-3.39 [-10.03, 3.25]                |
|Forcepoint ThreatSeeker                  |      29.5|        28.8|-0.71 [-7.03, 5.60]                 |
|Bitdefender                              |      33.1|        33.6|0.50 [-6.06, 7.06]                  |
|alphaMountain                            |      27.5|        27.6|0.08 [-6.13, 6.30]                  |
|Counting people without browsing as zero |      29.8|        27.5|-2.28 [-8.36, 3.79]                 |

## Gaps with other measures and samples

The columns are different ways to decide what is pornography, then different samples. Bands are the paper's 95% intervals.

![Partisan gaps at each quantile, by measure and sample](../figs/robustness_gaps.png)

At the 90th percentile:


|Measure or sample                        |Hours              |Hours, adjusted    |% of time            |% of time, adjusted |
|:----------------------------------------|:------------------|:------------------|:--------------------|:-------------------|
|Main measure                             |0.81 [0.34, 1.27]  |0.00 [-0.08, 0.08] |3.03 [-1.68, 7.75]   |0.08 [-0.66, 0.82]  |
|YouGov, categorized pages only           |0.66 [-0.09, 1.42] |0.00 [-0.08, 0.08] |4.59 [-1.80, 10.98]  |0.10 [-0.66, 0.85]  |
|piedomains                               |0.24 [-0.44, 0.91] |0.00 [-0.08, 0.08] |1.70 [-1.61, 5.00]   |0.06 [-0.40, 0.52]  |
|Forcepoint ThreatSeeker                  |0.55 [-0.13, 1.23] |0.00 [-0.10, 0.10] |2.34 [-2.04, 6.72]   |0.10 [-0.61, 0.80]  |
|Bitdefender                              |0.55 [-0.02, 1.12] |0.00 [-0.11, 0.11] |2.17 [-1.26, 5.61]   |0.09 [-0.61, 0.79]  |
|alphaMountain                            |0.52 [-0.22, 1.26] |0.00 [-0.08, 0.08] |2.11 [-1.82, 6.04]   |0.06 [-0.67, 0.79]  |
|Counting people without browsing as zero |0.80 [0.41, 1.18]  |0.01 [-0.06, 0.08] |2.91 [-1.03, 6.84]   |0.04 [-0.51, 0.60]  |
|Only people with recorded time           |2.18 [-0.07, 4.43] |2.53 [1.29, 3.76]  |1.82 [-13.46, 17.11] |6.54 [-1.71, 14.79] |

## Other ways to adjust

A quantile regression with covariates compares Republicans and Democrats who share an age, gender, race, education and region, and assumes one gap for all such groups. Reweighting asks a different question: how would the two parties' whole distributions differ if Democrats had the Republicans' demographics? Intervals are from 1,000 bootstrap samples of people.


|Gap in hours                                            |p80                |p85                |p90                |p95                 |
|:-------------------------------------------------------|:------------------|:------------------|:------------------|:-------------------|
|Everyone, unadjusted                                    |0.07 [-0.06, 0.32] |0.40 [-0.08, 0.86] |0.81 [0.03, 1.73]  |1.05 [-0.60, 3.85]  |
|Everyone, covariates in the regression (paper)          |0.00 [0.00, 0.03]  |0.01 [0.00, 0.04]  |0.00 [-0.03, 0.08] |0.01 [-0.11, 1.46]  |
|Everyone, Democrats reweighted to match Republicans     |0.06 [-0.10, 0.31] |0.37 [-0.08, 0.84] |0.89 [0.02, 1.79]  |1.40 [-0.80, 4.23]  |
|People with recorded time, unadjusted                   |1.02 [-0.20, 3.93] |2.51 [-0.21, 4.17] |2.18 [-0.50, 9.41] |5.36 [-4.11, 10.83] |
|People with recorded time, covariates in the regression |0.75 [-0.89, 2.85] |1.29 [-1.26, 3.96] |2.53 [-1.55, 5.94] |3.66 [-4.08, 7.49]  |

## Standard errors in the tail

The paper's standard errors use one density of the residuals for everyone, as Stata and statsmodels do. `quantreg` can estimate the density person by person or resample people (2,000 times).


|Outcome   |Quantile |Adjusted |   Gap| Paper| Person-by-person density| Bootstrap|
|:---------|:--------|:--------|-----:|-----:|------------------------:|---------:|
|Hours     |p85      |No       |  0.40|  0.15|                     0.26|      0.26|
|Hours     |p85      |Yes      |  0.01|  0.03|                     0.05|      0.02|
|Hours     |p90      |No       |  0.81|  0.24|                     0.28|      0.39|
|Hours     |p90      |Yes      |  0.00|  0.04|                     0.08|      0.04|
|Hours     |p95      |No       |  1.05|  0.90|                     1.31|      1.27|
|Hours     |p95      |Yes      |  0.01|  0.07|                     0.13|      0.41|
|% of time |p85      |No       |  2.04|  0.72|                     1.11|      1.51|
|% of time |p85      |Yes      |  0.01|  0.20|                     0.32|      0.12|
|% of time |p90      |No       |  3.03|  2.40|                     2.56|      2.74|
|% of time |p90      |Yes      |  0.08|  0.38|                     0.61|      0.44|
|% of time |p95      |No       | 10.16| 11.26|                     9.37|      9.73|
|% of time |p95      |Yes      |  0.28|  0.42|                     0.80|      2.63|

## Distributions by party

People who visited a pornographic site, on a log scale:

![Percentiles of consumption by party](../figs/robustness_distributions.png)

The top percentiles, which the paper's tables cut at the 95th:


|percentile | Republicans (hours)| Democrats (hours)| Republicans (% of time)| Democrats (% of time)|
|:----------|-------------------:|-----------------:|-----------------------:|---------------------:|
|p90        |                 5.6|               3.5|                    35.8|                  34.2|
|p95        |                12.4|               6.9|                    46.0|                  52.4|
|p96        |                12.5|               9.3|                    54.8|                  58.3|
|p97        |                13.2|              10.5|                    63.2|                  62.0|
|p98        |                15.1|              11.0|                    68.5|                  63.5|
|p99        |                18.3|              23.0|                    71.8|                  69.6|
|p100       |                18.8|              45.2|                    87.5|                  77.2|

Visits, for everyone who visited a pornographic site:


|percentile | Visits| % of visits|
|:----------|------:|-----------:|
|p0         |      1|         0.0|
|p10        |      3|         0.1|
|p20        |      4|         0.2|
|p30        |      8|         0.4|
|p40        |     18|         0.9|
|p50        |     35|         1.6|
|p60        |     54|         3.6|
|p70        |    105|         6.3|
|p80        |    206|        10.4|
|p90        |    426|        22.9|
|p95        |    907|        35.1|

All percentiles when `piedomains` classifies the sites:


|percentile | Republicans (hours)| Democrats (hours)| Republicans (% of time)| Democrats (% of time)|
|:----------|-------------------:|-----------------:|-----------------------:|---------------------:|
|p0         |                 0.0|               0.0|                     0.0|                   0.0|
|p10        |                 0.0|               0.0|                     0.0|                   0.0|
|p20        |                 0.0|               0.0|                     0.1|                   0.0|
|p30        |                 0.0|               0.0|                     0.2|                   0.1|
|p40        |                 0.1|               0.0|                     0.5|                   0.2|
|p50        |                 0.3|               0.1|                     1.1|                   0.7|
|p60        |                 0.6|               0.2|                     3.3|                   1.3|
|p70        |                 0.9|               0.4|                     5.3|                   3.0|
|p80        |                 1.7|               1.0|                    10.6|                   7.0|
|p90        |                 3.2|               2.5|                    32.5|                  17.7|
|p95        |                 8.1|               3.9|                    39.2|                  39.2|

## Concentration by party

Left: time per visitor and site on the ten most-used sites and on all others. Right: how visitors divide their time among their own favorite sites.

![Concentration of time by party](../figs/robustness_concentration.png)

## Visitors and non-visitors

Mean (SD) or number (%). P-values are from Welch t tests and chi-squared tests; SMD is the absolute standardized mean difference.


|                              | Missing |    Total     |     No      |      Yes      | P-value |  SMD  |
|:-----------------------------|:-------:|:------------:|:-----------:|:-------------:|:-------:|:-----:|
|Minutes                       |   65    | 36.8 (171.1) |  0.0 (0.0)  | 115.8 (288.1) | <0.001  | 0.569 |
|% of time                     |   65    |  3.3 (11.0)  |  0.0 (0.0)  |  10.3 (17.6)  | <0.001  | 0.829 |
|Visits                        |   65    | 59.9 (279.6) |  0.0 (0.0)  | 188.3 (471.2) | <0.001  | 0.566 |
|% of visits                   |   65    |  2.3 (7.6)   |  0.0 (0.0)  |  7.2 (12.1)   | <0.001  | 0.849 |
|Party                         |   120   |              |             |               |  0.226  | 0.115 |
|Democrat                      |         |  530 (49.1)  | 343 (49.4)  |  158 (48.8)   |         |       |
|Independent                   |         |  194 (18.0)  | 117 (16.8)  |   68 (21.0)   |         |       |
|Republican                    |         |  356 (33.0)  | 235 (33.8)  |   98 (30.2)   |         |       |
|Party (7-point)               |   120   |  3.6 (2.2)   |  3.6 (2.2)  |   3.6 (2.1)   |  0.580  | 0.037 |
|2020 presidential vote        |   170   |              |             |               | <0.001  | 0.287 |
|Biden                         |         |  419 (40.7)  | 281 (42.8)  |  114 (36.2)   |         |       |
|Trump                         |         |  341 (33.1)  | 230 (35.1)  |   91 (28.9)   |         |       |
|Other or did not vote         |         |  270 (26.2)  | 145 (22.1)  |  110 (34.9)   |         |       |
|Age                           |    0    | 48.5 (18.1)  | 50.3 (18.2) |  45.1 (17.1)  | <0.001  | 0.296 |
|Gender                        |    0    |              |             |               | <0.001  | 0.695 |
|Male                          |         |  565 (47.1)  | 287 (37.1)  |  252 (69.8)   |         |       |
|Female                        |         |  635 (52.9)  | 487 (62.9)  |  109 (30.2)   |         |       |
|Race                          |    0    |              |             |               |  0.059  | 0.193 |
|White                         |         |  762 (63.5)  | 502 (64.9)  |  219 (60.7)   |         |       |
|Black                         |         |  152 (12.7)  |  86 (11.1)  |   58 (16.1)   |         |       |
|Hispanic                      |         |  176 (14.7)  | 113 (14.6)  |   55 (15.2)   |         |       |
|Asian                         |         |   49 (4.1)   |  37 (4.8)   |    9 (2.5)    |         |       |
|Other                         |         |   61 (5.1)   |  36 (4.7)   |   20 (5.5)    |         |       |
|Education                     |    0    |              |             |               |  0.067  | 0.172 |
|No HS                         |         |   73 (6.1)   |  46 (5.9)   |   22 (6.1)    |         |       |
|HS                            |         |  354 (29.5)  | 228 (29.5)  |  115 (31.9)   |         |       |
|Some college or 2-year degree |         |  350 (29.2)  | 210 (27.1)  |  117 (32.4)   |         |       |
|College                       |         |  423 (35.3)  | 290 (37.5)  |  107 (29.6)   |         |       |
|Region                        |    8    |              |             |               |  0.659  | 0.081 |
|Northeast                     |         |  210 (17.6)  | 140 (18.3)  |   60 (16.7)   |         |       |
|Midwest                       |         |  239 (20.1)  | 147 (19.2)  |   78 (21.7)   |         |       |
|South                         |         |  502 (42.1)  | 328 (42.8)  |  146 (40.6)   |         |       |
|West                          |         |  241 (20.2)  | 152 (19.8)  |   76 (21.1)   |         |       |

## States

Averages for the 34 states with at least 10 people. Most rest on few people.

![State averages](../figs/robustness_states.png)
