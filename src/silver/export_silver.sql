-- Export of the silver layer from the dbt database to S3 in the Parquet format
-- (lab 05, "Export the Silver Layer to Parquet", and lab 04, "Parquet export").
-- Run from the root of the project, after dbt build (README, step 7):
--   duckdb -readonly src/dgac_dbt/dgac.duckdb -init init.sql -c ".read src/silver/export_silver.sql"

-- Silver: one row per airport and month
COPY (SELECT * FROM main_silver.stg_airport_traffic ORDER BY month_start, airport_code)
TO (getvariable('bucket') || '/silver/dgac/airport_traffic.parquet') (FORMAT parquet);

-- Check: number of rows of the exported file
SELECT 'silver/dgac/airport_traffic.parquet' AS file, count(*) AS rows
FROM read_parquet(getvariable('bucket') || '/silver/dgac/airport_traffic.parquet');
