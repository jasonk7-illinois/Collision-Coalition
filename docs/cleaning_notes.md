\### clean\_crashes.py script:

start rows: 649850

removed 0 repeats

removed 0 rows where the date was not a real possible date

weather\_condition - 40886 UNKNOWN changed to empty

roadway\_surface\_cond - 64001 UNKNOWN changed to empty

lighting\_condition - 33589 UNKNOWN changed to empty

most\_severe\_injury - 0 UNKNOWN changed to empty

posted\_speed\_limit - 2385 values changed to empty

injuries\_total - 1551 missing values left empty

saved data/clean/crashes\_clean.csv with 649850 rows



\### clean\_weather.py script:

start rows: 2192

removed 0 repeats

prcp\_in - 0 missing

snow\_in - 0 missing

tmax\_f - 0 missing

tmin\_f - 0 missing

awnd\_mph - 0 missing

emptied 0 days where the low was greater than the high



\### clean\_ridership.py script:

start rows: 2192

removed 0 repeats

fixed 0 days where the total did not equal bus + rail

