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

**Distribution of Partisan Differences in Hours Spent on Pornographic Sites**
<p align="center"><img width="55%" src="./figs/quantile_reg_duration_adult.png"></p>

**Distribution of Partisan Differences in Percentage of Time Spent on Pornographic Sites**
<p align="center"><img width="55%" src="./figs/quantile_reg_proportion_duration_adult.png"></p>

### Replication Materials
* [Data](https://dataverse.harvard.edu/dataset.xhtml?persistentId=doi:10.7910/DVN/VIV4TS)
* [Scripts](scripts/)
  * `python scripts/build_page_visits.py path/to/web_export` prepares the browsing records; the numbered notebooks follow in order.
  * Set `CATEGORIZED_ONLY=1` when running notebooks 20, 30 and 31 to produce the Appendix D results.
* [Tables](tabs/)
* [Figures](figs/)
* [Manuscript](ms/)

### Note

We measure pornographic content on domains using [piedomains](https://github.com/themains/piedomains) (and the YouGov-provided classifications).

### Authors

Lucas Shen and Gaurav Sood
