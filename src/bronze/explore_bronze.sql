-- Bronze exploration with DuckDB (lab 04): reads the 36 raw files directly on S3 and counts the data quality issues.
-- Run from the root of the project, after creating init.sql: duckdb -init init.sql -c ".read src/bronze/explore_bronze.sql"

-- Dialect detected by DuckDB on one file: delimiter, quote and header
SELECT Delimiter, Quote, HasHeader
FROM sniff_csv(getvariable('bucket') || '/bronze/dgac/ASP_APT_2019.csv');

-- The 36 yearly files are read at once. Every column is kept as text,
-- the types are only set in the silver layer
CREATE OR REPLACE VIEW bronze_apt AS
FROM read_csv(
  getvariable('bucket') || '/bronze/dgac/ASP_APT_*.csv',
  delim = ';',
  header = true,
  all_varchar = true);

DESCRIBE bronze_apt;

-- Number of rows, airports and period covered
SELECT count(*) AS rows, count(DISTINCT APT) AS airports, min(ANMOIS) AS first_month, max(ANMOIS) AS last_month
FROM bronze_apt;

-- Statistics of every column (null percentage, approximate distinct values)
SELECT column_name, column_type, approx_unique, null_percentage
FROM (SUMMARIZE bronze_apt);

-- Quality check 1: duplicated airport/month rows
SELECT ANMOIS, APT, count(*) AS occurrences
FROM bronze_apt
GROUP BY ANMOIS, APT
HAVING count(*) > 1;

-- Quality check 2: freight values written with a decimal comma (917,7 instead of 917.7)
SELECT
  sum(CASE WHEN APT_FRP_dep LIKE '%,%' OR APT_FRP_arr LIKE '%,%' THEN 1 ELSE 0 END) AS freight_decimal_comma,
  count(*) AS rows
FROM bronze_apt;

-- Quality check 3: negative freight values (impossible for a weight in tonnes)
SELECT ANMOIS, APT, APT_NOM, APT_FRP_dep, APT_FRP_arr
FROM bronze_apt
WHERE APT_FRP_dep LIKE '-%' OR APT_FRP_arr LIKE '-%'
ORDER BY ANMOIS;

-- Quality check 4: months without any passenger (cargo-only airports)
SELECT count(*) AS zero_passenger_rows
FROM bronze_apt
WHERE APT_PAX_dep = '0' AND APT_PAX_arr = '0' AND APT_PAX_tr = '0';

-- Quality check 5: airport names quoted because of an apostrophe (NICE-COTE D'AZUR)
SELECT DISTINCT APT, APT_NOM
FROM bronze_apt
WHERE APT_NOM LIKE '%''%';

-- Quality check 6: incomplete years (airport with traffic during less than 12 months)
SELECT year, count(*) AS incomplete_airports
FROM (
  SELECT left(ANMOIS, 4) AS year, APT, count(*) AS months
  FROM bronze_apt
  GROUP BY ALL
  HAVING count(*) < 12
)
GROUP BY year
ORDER BY year;

-- Number of airports with traffic per year: the list of airports changes over time
SELECT left(ANMOIS, 4) AS year, count(DISTINCT APT) AS airports, count(*) AS rows
FROM bronze_apt
GROUP BY year
ORDER BY year;