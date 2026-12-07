# turn off matplotlib's mac font lookup, it crashes on newer macos. charts use matplotlib's own font anyway
import os
os.environ["MPL_IGNORE_SYSTEM_FONTS"] = "1"
# Everything in this project can be run using the snakemake format as seen in the snakemake lab.
# Each rule will call a script. Snakemake will use the input/output of the rules to determine execution order.
# To run the snakemake workflow execute: snakemake --cores 1 --forceall from the project main folder.

# This rule specifies the output of interest to the workflow. Asking for these files requires snakemake to run all other rules first.
rule all:
    input:
        "docs/quality_pre_integration.csv",
        "docs/quality_post_integration.csv",
        "results/crashes_by_weather.png",
        "results/ridership_vs_crashes.png"

# First step of the workflow downloads the raw data. Scripts will check the sha-256 value of files if they are already downloaded.
# Snakemake will write each script’s standard out to the log directory and next rules will wait for completion of preceding rules.
# Raw csv data files are deliberately omitted as output in order to prevent snakemake from automatically removing them.
rule acquire_crashes:
    output:
        "logs/acquire_crashes.txt"
    shell:
        "python scripts/acquire_crashes.py > {output}"

rule acquire_weather:
    output:
        "logs/acquire_weather.txt"
    shell:
        "python scripts/acquire_weather.py > {output}"

rule acquire_ridership:
    output:
        "logs/acquire_ridership.txt"
    shell:
        "python scripts/acquire_ridership.py > {output}"

# Second step is to review raw data.
rule assess_raw:
    input:
        "logs/acquire_crashes.txt",
        "logs/acquire_weather.txt",
        "logs/acquire_ridership.txt"
    output:
        "docs/quality_pre_integration.csv"
    shell:
        "python scripts/assess_raw.py"

# Third step, data cleanup.
rule clean_crashes:
    input:
        "logs/acquire_crashes.txt"
    output:
        "data/clean/crashes_clean.csv"
    shell:
        "python scripts/clean_crashes.py"

rule clean_weather:
    input:
        "logs/acquire_weather.txt"
    output:
        "data/clean/weather_clean.csv"
    shell:
        "python scripts/clean_weather.py"

rule clean_ridership:
    input:
        "logs/acquire_ridership.txt"
    output:
        "data/clean/ridership_clean.csv"
    shell:
        "python scripts/clean_ridership.py"

# Fourth step is to load each of the data files into DuckDB and join them together.
rule load_db:
    input:
        "scripts/schema.sql",
        "data/clean/crashes_clean.csv",
        "data/clean/weather_clean.csv",
        "data/clean/ridership_clean.csv"
    output:
        "data/collision.duckdb"
    shell:
        "python scripts/load_db.py"

rule integrate:
    input:
        "scripts/integrate.sql",
        "data/collision.duckdb"
    output:
        "data/clean/daily_integrated.csv"
    shell:
        "python scripts/integrate.py"

# Fifth step is evaluating the quality of the joined data.
rule assess_integrated:
    input:
        "data/clean/daily_integrated.csv",
        "data/clean/crashes_clean.csv"
    output:
        "docs/quality_post_integration.csv"
    shell:
        "python scripts/assess_integrated.py"

# Step 6: Analysis and visualization.
rule analyze:
    input:
        "data/clean/daily_integrated.csv"
    output:
        "results/crashes_by_weather.csv",
        "results/crashes_by_weather.png",
        "results/ridership_vs_crashes.csv",
        "results/ridership_vs_crashes.png"
    shell:
        "python scripts/analyze.py"