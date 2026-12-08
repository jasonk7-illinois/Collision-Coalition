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

ER diagram: [docs/er_diagram.pdf](docs/er_diagram.pdf)

### Storage Model:
We used DuckDB to store and integrate the three cleaned datasets. The database is structured using [schema.sql](scripts/schema.sql), which defines a separate table for traffic crashes, weather, and CTA ridership. Each table has its own primary key to ensure each individual record can still be uniquely identified. The tables also use specific data types based on the information stored, which includes dates, timestamps, strings, integers, and decimals.

The crashes table contains 649,850 records with ten columns, including the unique crash identifier, timestamp, date, weather conditions, roadway surface conditions, lighting conditions, injury information, and posted speed limit. Unlike the other two datasets, multiple records in the crashes table can share a date because multiple crashes can happen on the same day. Because of this, crash_record_id is used as the primary key instead of the date.

The weather table contains 2,192 records with six columns, including date, precipitation, snowfall, maximum temperature, minimum temperature, and average wind speed. Since the weather dataset contains only one observation each day, weather_date is used as the primary key, and the cleaned weather data is stored in [weather_clean.csv](data/clean/weather_clean.csv).

The ridership table contains 2,192 records and five columns, including service date, day type, bus ridership, rail ridership, and total ridership. Similar to the weather dataset, there is only one record each day, allowing service_date to be used as the primary key. The cleaned ridership data is stored in [ridership_clean.csv](data/clean/ridership_clean.csv).

The [load_db.py](scripts/load_db.py) script runs the SQL schema and loads the cleaned crashes csv, weather csv, and ridership csv, into their respective tables in the DuckDB database using SQL COPY statements. The database is saved locally as data/collision.duckdb and can be recreated by running the workflow. The script also returns the number of records in each table to verify that all datasets were loaded. The cleaned crash dataset, data/clean/crashes_clean.csv, is generated locally rather than stored in the repository because of its large file size.

### Entity Relationship Diagram ([ER Diagram](docs/er_diagram.pdf))
The [ER Diagram](docs/er_diagram.pdf) shows the structure of the database and how the three datasets are related to one another. The diagram includes five entities: Traffic Crashes, Daily Crashes, NOAA Weather, CTA Ridership, and Daily Integrated Data. 

The relationship between Traffic Crashes and Daily Crashes is many-to-one (N:1) because multiple crashes are summarized into one single record for each day. The Daily Crashes entity contains values we calculated such as the total number of crashes, the number of crashes involving injuries, the total number of injuries(including fatalities),the number of fatalities, and the number of crashes where precipitation was reported. 

Once the crash data is aggregated, the Daily Crashes, NOAA Weather, and CTA Ridership entities each have one record per day. Each of these has a one-to-one (1:1) relationship with the Daily Integrated Data entity for the dates in our dataset. This allows us to combine the information from all three sources without repeating the weather or ridership data for each crash.

The [ER Diagram](docs/er_diagram.pdf) uses rectangles to represent entities, diamonds to represent relationships, and ovals to represent attributes. Any identifying attributes are underlined, and derived attributes use dashed ovals. The derived attributes include the crash date from the timestamp, the daily crash summaries, and indicators identifying whether information was available from each source.

### Data Integration
The three datasets were integrated using [integrate.sql](scripts/integrate.sql) and [integrate.py](scripts/integrate.py). Although each dataset contains information about the date, the original crash dataset has a different level of granularity from the weather and ridership datasets. If we joined the datasets directly, the daily weather and ridership values would be repeated for each individual crash on the same date.

To address this, we aggregated the crash records by date using SQL GROUP BY, which created an intermediate table called daily_crashes, containing the total number of crashes and other relevant crash statistics for each day. We also calculated separate counts for crashes with known injury and weather information so that missing values wouldn't be treated as actual observations when we calculated the percentages.

Then we used full outer joins to combine the three tables based on their date columns. We chose to use a full outer join instead of an inner join because it allows us to keep dates in the integrated dataset even if information is missing from one of the sources. We also used the SQL COALESCE function to create a common date column from the available dates across the datasets. We included three additional columns, has_crashes, has_weather, and has_ridership, to identify whether each source contained information for a given date.

The final, fully integrated table, daily_integrated, is exported to [daily_integrated.csv](data/clean/daily_integrated.csv), which contains 20 columns and 2,192 rows, with one row for each day between January 1, 2019 and December 31, 2024. All 2,192 dates matched across the three datasets, and the aggregated crash counts totaled 649,850, which matches the number of individual crashes we had before integration. We also didn't have any duplicate dates or missing values in [daily_integrated.csv](data/clean/daily_integrated.csv).

By integrating the three datasets at the daily level, we can compare the changes in traffic crashes and injury rates, with daily weather conditions and CTA ridership without duplicating observations. This allows us to address our research questions with a consistent unit of observation across the three datasets, but aggregating the crash data by date also removes the information about each crash, including the specific times they occurred. Because of this, the integrated dataset is better for identifying daily patterns, rather than explaining the cause of individual crashes.


<!-- (Saif + Jason) up to 2,000 words: each dataset's structure, content, file locations, ethical/legal constraints, how it relates to the questions; storage model and ER diagram. -->

## Data quality

We evaluated the crash, O'Hare weather, and CTA ridership datasets before and after integration. All three datasets cover the period from January 1, 2019, to December 31, 2024. We evaluated each dataset based on four dimensions: accuracy, completeness, timeliness, and consistency.

For accuracy, we checked whether dates, numerical values, and category labels were valid. For completeness, we checked for missing values and missing study dates. Timeliness was evaluated based on the date range and acquisition timestamps of the files. For consistency, we checked for repeated records and whether related fields agreed with each other. The full results before cleaning are in [quality_pre_integration.md](docs/quality_pre_integration.md) and [quality_pre_integration.csv](docs/quality_pre_integration.csv).

### 1. Traffic crashes

The raw crash dataset contains 649,850 reported crashes. All crash timestamps parsed successfully and none fell outside the 2019–2024 range. The assessment flagged 2,385 posted speed limits that did not follow our accepted range of 5 to 70 mph in multiples of 5. Of these, 1,971 contain a speed limit of zero and the remaining 414 contain other values that fail the rule.

The main completeness issues are in the condition and injury-related fields. Although the condition fields are populated in every raw record, some of the values are listed as UNKNOWN.

Number of records labeled UNKNOWN:
- weather_condition = 40,886 (6.29%)
- roadway_surface_cond = 64,001 (9.85%)
- lighting_condition = 33,589 (5.17%)

Missing records in each injury-related field:
- most_severe_injury = 1,555
- injuries_total = 1,551
- injuries_fatal = 1,551

The approximate populated share of each injury-related field is 99.76%. The missing values matter because our analysis looks at the relationship between weather conditions and injury crashes. An unknown condition is not an actual weather observation, and missing injury information does not mean that nobody was injured.

The crash data covers all expected study dates. There are no repeated crash IDs, negative recorded total injury counts, or records where fatal injuries exceed total injuries.

### 2. O'Hare weather

The weather dataset contains 2,192 records, with each station day being a unit of observation. All dates parsed successfully and all seven fields are populated. Precipitation, snowfall, and temperatures fell within the project's accepted ranges.

Daily maximum temperatures range from -10°F to 100°F, while daily minimum temperatures range from -23°F to 81°F. There are no repeated dates or days where the minimum temperature exceeds the maximum temperature. The file covers the entire study period. One limitation is that the observations come from O'Hare, which may not reflect the weather conditions at every crash location in Chicago.

### 3. CTA ridership

The ridership dataset also contains 2,192 records. All five fields are populated and no study dates are missing. All day-type codes are valid, and no bus, rail, or total ridership count is zero or negative.

The assessment flagged 36 Monday–Friday dates coded U. Since U represents Sunday or holiday service, these dates are not automatically errors. There are no repeated service dates or cases where bus and rail boardings do not equal total rides. The date range also matches the crash and weather datasets.

### 4. Post-integration assessment

We evaluated the four dimensions again after joining the cleaned datasets by date. The full results are in [quality_post_integration.md](docs/quality_post_integration.md) and [quality_post_integration.csv](docs/quality_post_integration.csv).

Results from the [integrated dataset](data/clean/daily_integrated.csv):
- Dates matched across all three datasets = 2,192 (100%)
- Unmatched dates = 0
- Repeated dates = 0
- Total crashes after daily aggregation = 649,850
- Populated share of all 20 columns = 100%

All three sources are represented from January 1, 2019, to December 31, 2024. No inconsistencies were found in the daily injury counts, ridership totals, or minimum and maximum temperatures. The total number of crashes also matches the original raw count and the documented cleaned count, although the separate cleaned crash file was not independently counted for this assessment.

For semantic accuracy, we compared officer-reported weather conditions with NOAA weather observations. The average daily share of known weather reports indicating rain or snow is 2.38% on dry days and 37.81% on wet days. The correlation between NOAA precipitation and the share of reports indicating rain or snow is 0.549. This shows that reports are more likely to indicate precipitation when NOAA records it, but does not confirm the accuracy of every individual report.

Although there are no missing values in the integrated file, the original crash reports still have missing information. Of the 649,850 crashes, 648,299 have known injury information and 608,964 have known weather information. These differences should be accounted for when calculating shares of crashes. Daily aggregation also removes location and time-of-day detail, so the data is more suitable for studying daily patterns than individual crashes.

## Data cleaning

We used three Python scripts to clean the datasets based on the issues identified in the pre-integration assessment. Each script reads the raw data and saves a separate cleaned CSV. The original files are not modified. Most of the issues were in the crash dataset, while the weather and ridership datasets mainly needed their dates, column names, and values standardized before integration.

### 1. Traffic crashes

The [clean_crashes.py](scripts/clean_crashes.py) script combines the six yearly crash files and performs the following cleaning steps:

**Repeated crash IDs:** The raw assessment found no repeated crash IDs. The script still removes duplicates based on the crash ID so that the same crash is not counted more than once during aggregation. Based on the raw assessment, no records should be removed by this step.

**Crash dates:** All raw crash timestamps parsed successfully. The script parses the timestamps again and removes records with invalid dates if any are found. It preserves the original time information and creates a separate date field in YYYY-MM-DD format. This allows multiple crashes on the same date to be aggregated and joined with the daily weather and ridership records.

**UNKNOWN category labels:** The raw assessment found UNKNOWN values in the weather, roadway surface, and lighting fields. The script removes surrounding whitespace, converts category labels to uppercase, and replaces UNKNOWN labels with missing values in the condition and injury severity fields.

Number of UNKNOWN values identified before cleaning:
- Weather conditions = 40,886
- Roadway surface conditions = 64,001
- Lighting conditions = 33,589

These counts should not be added together because a single crash can have missing information in multiple fields. Converting these labels to missing values makes the lack of information clear. It does not recover the actual conditions or remove the entire crash record.

**Posted speed limits:** The assessment flagged 2,385 values that do not meet our accepted range of 5 to 70 mph in multiples of 5. The script uses the same rule and replaces these values with missing values. We do not assign an estimated speed limit because there is not enough information to determine the correct value.

**Injury counts:** There are 1,551 missing values in both the injuries_total and injuries_fatal fields. The script converts these counts to integers that allow missing values. This prevents a missing injury count from being interpreted as an actual zero. The cleaned data is sorted by timestamp and crash ID and saved to `data/clean/crashes_clean.csv`.

### 2. O'Hare weather

The [clean_weather.py](scripts/clean_weather.py) script mainly standardizes the format of the weather data. There were no invalid dates, repeated dates, missing study dates, or temperature inconsistencies identified before cleaning.

The script removes whitespace from the headers and values and treats empty strings as missing. The dates are then standardized and any repeated dates are removed as a precaution. The numerical measurements are converted to numeric values and the column names are changed to specify their units:
- prcp_in and snow_in = inches
- tmax_f and tmin_f = degrees Fahrenheit
- awnd_mph = miles per hour

The script also checks whether the minimum temperature exceeds the maximum temperature. If this occurs, both temperature readings are set to missing rather than assuming which reading is correct. No such cases were identified in the raw assessment. The output is [weather_clean.csv](data/clean/weather_clean.csv), which retains the full daily coverage of the study period.

### 3. CTA ridership

The [clean_ridership.py](scripts/clean_ridership.py) script standardizes service dates and removes repeated dates. The raw assessment found no invalid or repeated dates, but the check ensures that each service date can be used as a unique key for integration.

The day-type codes are converted to more descriptive labels:
- W = WEEKDAY
- A = SATURDAY
- U = SUNDAY_HOLIDAY

The 36 weekday dates coded U are not automatically changed to WEEKDAY because they may represent holidays. The original classification is preserved.

The script also converts bus, rail, and total ride counts to integers that allow missing values. It checks that bus and rail boardings equal total rides and recalculates the total if the two do not agree. The raw assessment found zero mismatches, so no total corrections are expected. The cleaned results are saved to [ridership_clean.csv](data/clean/ridership_clean.csv).

### Results of cleaning

The integrated dataset contains all 2,192 study dates and 649,850 crashes, with no repeated dates or violations of the measured consistency rules. This indicates that cleaning and integration preserved the expected daily coverage. The counts of individual cleaning operations above are based on the pre-integration findings and the script rules; the exact number of changes made by each operation should be confirmed against the cleaning logs. The remaining missing crash information is still a limitation of the analysis.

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
