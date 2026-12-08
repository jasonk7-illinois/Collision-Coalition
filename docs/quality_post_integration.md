# Post-integration Data Quality Assessment

We evaluated the integrated crash, weather, and CTA ridership dataset after cleaning and joining the three sources by date. It covers the period from January 1, 2019, to December 31, 2024. The integrated dataset is evaluated for accuracy, completeness, timeliness, and consistency.

## Assessment method

The results in quality_post_integration.csv follow the checks in scripts/assess_integrated.py from the repository. The daily measurements were calculated using daily_integrated.csv. The cleaned crash record count comes from the project README, and the individual source date ranges were determined using the source indicators in the integrated file. The separate cleaned source files were not independently checked.

Dataset record count:
- Integrated dataset = 2,192 (Each day is a unit of observation)
- Total reported traffic crashes = 649,850
- Total columns in the integrated dataset = 20

## 1. Accuracy

To evaluate semantic accuracy, we compared the weather conditions reported by officers with the daily weather observations from NOAA. We calculated the share of crash reports indicating rain or snow for each day, using only crashes with known weather conditions.

A dry day is defined as a day with no recorded precipitation or snowfall. A wet day is defined as a day with at least 0.1 inches of precipitation or snowfall. Days with positive measurements below this threshold in both fields are excluded from the dry and wet day comparison.

Results of the weather comparison:
- NOAA dry days = 1,410
- NOAA wet days = 541
- Average share of crash reports indicating rain or snow on dry days = 2.38%
- Average share of crash reports indicating rain or snow on wet days = 37.81%
- Correlation between NOAA precipitation and the share of reports indicating rain or snow = 0.549

Crash reports are more likely to indicate rain or snow on days when NOAA records precipitation or snowfall. The positive correlation also shows that higher recorded precipitation tends to correspond with a higher share of crashes reported under these conditions.

This does not mean every crash report is accurate. The NOAA observations come from O'Hare, so weather conditions at individual crash locations may differ. Precipitation recorded on a given day may also occur at a different time from when a crash happened.

## 2. Completeness

All 2,192 expected study dates are present in the integrated file. The assessment checks the has_crashes, has_weather, and has_ridership fields to determine whether each date has a match from the three datasets.

Number of dates represented by each dataset:
- Traffic crashes = 2,192
- O'Hare weather = 2,192
- CTA ridership = 2,192
- Dates with a match from all three datasets = 2,192 (100%)
- Unmatched dates = 0

All 20 fields in the integrated dataset are populated. However, this does not mean that all information from the original crash reports is available.

Of the 649,850 crash records:
- Crashes with known injury information = 648,299
- Crashes with known weather information = 608,964

The missing injury information and UNKNOWN weather conditions identified in the pre-integration assessment are still limitations. The integrated file accounts for this through separate counts of crashes with known injury and weather information. These counts should be used as denominators when calculating the corresponding shares.

## 3. Timeliness

The integrated dataset covers January 1, 2019, to December 31, 2024. The source indicators show that crashes, weather, and ridership are all represented throughout this period.

Date ranges represented in the integrated file:
- Traffic crashes = 2019-01-01 to 2024-12-31
- O'Hare weather = 2019-01-01 to 2024-12-31
- CTA ridership = 2019-01-01 to 2024-12-31
- Integrated dataset = 2019-01-01 to 2024-12-31

The date ranges match the expected project window and the coverage identified in the pre-integration assessment. No study dates are missing due to differences in temporal coverage. Since this is a historical study, the assessment focuses on whether the sources cover the same period rather than how recently individual records were published.

## 4. Consistency

There are no repeated dates in the integrated dataset. Each date has one row after the crash records were aggregated and joined with the weather and ridership data.

The sum of crash_count across the integrated dataset is 649,850. This matches the cleaned crash record count documented in the project README and the original raw record count from the pre-integration assessment.

The following consistency checks were performed:
- Repeated dates = 0
- Days where bus rides and rail rides do not equal total rides = 0
- Days with more injury crashes than total crashes = 0
- Days with more fatal injuries than total injuries = 0
- Days where the minimum temperature exceeds the maximum temperature = 0

These results show that the integrated dataset passes the measured consistency checks. The daily aggregation preserves the documented total number of crashes, and the relationships between the ridership, injury, and temperature fields remain logical after integration.

## Implications for analysis

The integrated dataset contains all 2,192 expected dates, with no unmatched dates or repeated date values. All three datasets cover the same study period, and no violations were found in the measured consistency checks. This supports using the integrated dataset to examine daily relationships between traffic crashes, weather conditions, and CTA ridership.

Some limitations identified before integration still remain. Missing information in the original crash reports cannot be recovered through cleaning or integration. O'Hare weather observations may not reflect conditions across all of Chicago, and aggregating crash records by date removes location and time-of-day detail. The results should therefore be used to examine daily patterns rather than to determine the causes of individual crashes.
