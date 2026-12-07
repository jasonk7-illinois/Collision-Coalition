# Weather, Transit Ridership, and Daily Traffic Crashes in Chicago


## Contributors

- Jason Kim (storage & integration)
- Joseph Choi (data quality & cleaning)
- Saif Farooq (analysis & documentation)
- Tim Cho (acquisition & workflow)

## Summary

Chicago has about 300 police-reported traffic accidents on a normal day, though the number varies widely. In our data, the lowest number was 85, and the highest was 583. We set out to find how much of this daily change was related to things that people can readily see each morning: the weather, and the number of people taking public transit as opposed to driving.

We used three public datasets for this project. First, the City of Chicago Traffic Crashes – Crashes table. Each row is one crash. Second, the weather at O’Hare airport from NOAA (precipitation, snowfall, high and low temperature, and wind). Third, the number of people using the CTA daily, on buses and trains. Our analysis is of January 1, 2019 to December 31, 2024, which is 2,192 days and 649,850 crashes.

We set out to answer three questions:

1. On days with rain, snow or below freezing temperatures, are there more crashes and do more of those crashes result in an injury compared to dry, mild days?
2. When people use the CTA more, are there fewer traffic crashes? This includes weekdays and weekends.
3. How accurate are the weather reports that officers fill out on traffic crash reports compared to actual measurements by NOAA?

Most of our effort was devoted to the initial stages of this project. Each raw dataset was retrieved by a Python script, which generated a SHA-256 hash in order to verify that subsequent runs did not use altered raw files. For each dataset, we reviewed completeness, timeliness, accuracy and consistency to create cleaning scripts to address any problems. As an example, weather conditions, lighting and road surface conditions were recorded as ‘UNKNOWN’ in 5-10% of crash records and approximately 2,400 crashes had a posted speed limit that wasn't a real limit, most of them 0. Once we cleaned the raw datasets we loaded them into DuckDB and summarized the crashes by day. Finally, we joined the three tables by date. The output table was consolidated to exactly one row for each of the 2,192 days in the dataset, and every day matched in all three sources. Crash counts for each of those days were correctly rolled up to the 649,850 crash records in our clean table. The whole analysis can be run with one Snakemake command.

What we found:

- Weather: On rainy days, there were on average 313 crashes compared to 299 on dry days above freezing and 273 on dry days below freezing. Snow days averaged 305 crashes. Though, snow days had the lowest percent of crashes with an injury (12.4% vs 15.8% on dry mild days). Likely, because of slower driving in snow, there are as many crashes as usual but less serious ones.
- Ridership: Contrary to what we anticipated, more people using the CTA did not correspond to a decrease in traffic crashes. Daily traffic crashes and CTA ridership both follow similar patterns and correlate positively at about 0.34 to 0.43 for weekdays, Saturdays, and Sundays/holidays, during standard years and years 2020-2021. This suggests that during days with high volume of traffic in the city, there is likely to be high volume of riders on public transit. Thus public transit ridership on its own is not enough to indicate reduction in traffic on the roads.
- Reporting accuracy: Weather reports on crash records completed by police officers generally correspond to the reports of NOAA. When NOAA reported dry conditions, only 2% of crash reports stated precipitation was present. On wet days (0.1 inch or greater of precipitation reported by NOAA) 38% of reports stated there was precipitation. The correlation of the NOAA precipitation and crash report precipitation is 0.55. Still, the match isn't perfect, partly because weather varies across the city and O’Hare is only one observation point.

## Data profile

<!-- (Saif + Jason) up to 2,000 words: each dataset's structure, content, file locations, ethical/legal constraints, how it relates to the questions; storage model and ER diagram. -->

## Data quality

<!-- (Joseph) 500–1,000 words: accuracy, completeness, timeliness, consistency, before and after integration. -->

## Data cleaning

<!-- (Joseph) up to 1,000 words: each cleaning step next to the quality finding it fixes. -->

## Findings

<!-- (Saif) ~500 words with numbers and at least one chart, e.g. ![Crashes by weather](results/crashes_by_weather.png) -->

## Future work

<!-- (All, collected by Jason) ~500–1,000 words. -->

## Challenges

<!-- (All, collected by Jason) ~500 words. -->

## Reproducing

This section walks you through how to go from downloading the code to the graphs in the results folder. Paths in the code are relative to the root folder, so there is no need to edit anything.

You’ll need Git and Python 3 (we used 3.12.7). Install the rest of the packages from [requirements.txt](requirements.txt) with the command in step 2. You can see the specific versions we used in the [requirements-freeze.txt](requirements-freeze.txt) file.

1. Clone the repository and check out the final release:
   ```bash
   git clone https://github.com/jasonk7-illinois/Collision-Coalition.git
   cd Collision-Coalition
   git checkout final-project
   ```
2. Make a virtual environment and install the packages:
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate        # on Windows: .venv\Scripts\activate
   pip install -r requirements.txt
   ```
3. Run the whole workflow:
   ```bash
   snakemake --cores 1 --forceall
   ```
   It should finish with 12 of 12 steps (100%) done in under a minute.

When you run the code, the 140 MB of raw data, which is already saved in the [data/raw/](data/raw/) folder, is not downloaded again. A check is done against the file hash saved in [data/raw/checksums.csv](data/raw/checksums.csv). If there is a difference, the code will fail with an error. To download fresh copies from the source portals, delete the data files and their rows in checksums.csv first. As new crash data is released daily, a fresh download would differ from our saved files and give different numbers.

One setting at the top of the [Snakefile](Snakefile) turns off matplotlib's macOS font lookup (MPL_IGNORE_SYSTEM_FONTS). On newer versions of macOS, that lookup crashes the chart step before anything gets drawn. On all machines, matplotlib’s default font is used to draw the charts.

The [Snakefile](Snakefile) is used to run the following scripts in order:

| Step | Script(s) | Output |
|---|---|---|
| 1. Acquire + verify | [acquire_crashes.py](scripts/acquire_crashes.py), [acquire_weather.py](scripts/acquire_weather.py), [acquire_ridership.py](scripts/acquire_ridership.py) | data/raw/*.csv, logs/ |
| 2. Pre-integration quality check | [assess_raw.py](scripts/assess_raw.py) | [docs/quality_pre_integration.csv](docs/quality_pre_integration.csv) |
| 3. Cleaning | [clean_crashes.py](scripts/clean_crashes.py), [clean_weather.py](scripts/clean_weather.py), [clean_ridership.py](scripts/clean_ridership.py) | data/clean/*_clean.csv |
| 4. Load into DuckDB | [load_db.py](scripts/load_db.py) with [schema.sql](scripts/schema.sql) | data/collision.duckdb |
| 5. Integration | [integrate.py](scripts/integrate.py) with [integrate.sql](scripts/integrate.sql) | [data/clean/daily_integrated.csv](data/clean/daily_integrated.csv) |
| 6. Post-integration quality check | [assess_integrated.py](scripts/assess_integrated.py) | [docs/quality_post_integration.csv](docs/quality_post_integration.csv) |
| 7. Analysis + charts | [analyze.py](scripts/analyze.py) | [results/](results/) |

Two files are rebuilt by the workflow and are not in the repository: data/clean/crashes_clean.csv (about 138 MB, too big for GitHub) and data/collision.duckdb.

## References

### Data

<!-- (Saif) dataset citations: City of Chicago crashes, NOAA NCEI daily summaries (USW00094846), CTA daily boarding totals, with access dates. -->

### Software

- Python Software Foundation. Python (version 3.12.7). https://www.python.org
- Reitz, K. Requests: HTTP for Humans (version 2.34.2). https://requests.readthedocs.io
- McKinney, W. (2010). Data structures for statistical computing in Python. Proceedings of the 9th Python in Science Conference, 56–61. (pandas version 3.1.2)
- Raasveldt, M., & Mühleisen, H. (2019). DuckDB: An embeddable analytical database. Proceedings of the 2019 International Conference on Management of Data (SIGMOD '19), 1981–1984. https://doi.org/10.1145/3299869.3320212 (version 2.0.1)
- Hunter, J. D. (2007). Matplotlib: A 2D graphics environment. Computing in Science & Engineering, 9(3), 90–95. https://doi.org/10.1109/MCSE.2007.55 (version 3.11.2)
- Mölder, F., Jablonski, K. P., Letcher, B., Hall, M. B., Tomkins-Tinch, C. H., Sochat, V., Forster, J., Lee, S., Twardziok, S. O., Kanitz, A., Wilm, A., Holtgrewe, M., Rahmann, S., Nahnsen, S., & Köster, J. (2021). Sustainable data analysis with Snakemake. F1000Research, 10, 33. https://doi.org/10.12688/f1000research.29032.2 (version 9.27.2)
