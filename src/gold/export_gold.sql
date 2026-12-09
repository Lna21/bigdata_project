-- Gold export (labs 04 and 05): copies the 3 dbt gold tables to S3 as Parquet files
-- Run from the root of the project, after dbt build (README, step 7):
--   duckdb -readonly src/dgac_dbt/dgac.duckdb -init init.sql -c ".read src/gold/export_gold.sql"

COPY (SELECT * FROM main_gold.airport_yearly ORDER BY year, passengers_rank)
TO (getvariable('bucket') || '/gold/dgac/airport_yearly.parquet') (FORMAT parquet);

COPY (SELECT * FROM main_gold.national_monthly ORDER BY month_start)
TO (getvariable('bucket') || '/gold/dgac/national_monthly.parquet') (FORMAT parquet);

COPY (SELECT * FROM main_gold.airport_recovery ORDER BY change_pct DESC)
TO (getvariable('bucket') || '/gold/dgac/airport_recovery.parquet') (FORMAT parquet);

-- Check: number of rows of each exported file
SELECT 'gold/dgac/airport_yearly.parquet' AS file, count(*) AS rows
FROM read_parquet(getvariable('bucket') || '/gold/dgac/airport_yearly.parquet')
UNION ALL
SELECT 'gold/dgac/national_monthly.parquet', count(*)
FROM read_parquet(getvariable('bucket') || '/gold/dgac/national_monthly.parquet')
UNION ALL
SELECT 'gold/dgac/airport_recovery.parquet', count(*)
FROM read_parquet(getvariable('bucket') || '/gold/dgac/airport_recovery.parquet');