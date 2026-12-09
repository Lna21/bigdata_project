-- Independent verification of the results (README, step 8).
-- 1. The passengers are recounted directly from the raw bronze files, without dbt.
-- 2. Both values are compared with the official DGAC statistical bulletin 2025
--    ("Bulletin statistique - Trafic aérien commercial - Année 2025", édition mai 2026,
--    pages 15 to 17, column "Pax totaux").
-- Run from the root of the project:
--   duckdb -init init.sql -c ".read src/gold/verify_results.sql"

-- Values copied by hand from the bulletin
CREATE OR REPLACE TABLE bulletin_2025 AS
SELECT * FROM (VALUES
  ('ALL',  'All French airports',     210590662, -1.8),
  ('LFPG', 'Paris-Charles de Gaulle',  72039807, -5.4),
  ('LFPO', 'Paris-Orly',               34927304,  9.6),
  ('LFOB', 'Beauvais-Tillé',            6676328, 67.6),
  ('LFBO', 'Toulouse-Blagnac',          7630871, -20.8),
  ('LFBD', 'Bordeaux-Mérignac',         5873275, -23.7)
) AS t(airport_code, airport_name, bulletin_passengers_2025, bulletin_change_vs_2019_pct);

-- Recount from the raw files: departing + arriving + transit passengers, per airport and year
CREATE OR REPLACE TABLE bronze_recount AS
SELECT
  APT AS airport_code,
  left(ANMOIS, 4) AS year,
  sum(cast(APT_PAX_dep AS bigint) + cast(APT_PAX_arr AS bigint) + cast(APT_PAX_tr AS bigint)) AS passengers
FROM read_csv(getvariable('bucket') || '/bronze/dgac/ASP_APT_*.csv', delim = ';', header = true, all_varchar = true)
WHERE left(ANMOIS, 4) IN ('2019', '2025')
GROUP BY ALL;

-- Gold results of the pipeline, read from the Parquet file exported to S3
CREATE OR REPLACE TABLE gold AS
FROM read_parquet(getvariable('bucket') || '/gold/dgac/airport_recovery.parquet');

-- Comparison per airport
SELECT
  b.airport_name,
  r.passengers AS bronze_recount_2025,
  g.passengers_2025 AS gold_2025,
  b.bulletin_passengers_2025,
  g.passengers_2025 - b.bulletin_passengers_2025 AS gap_with_bulletin,
  round(100 * (g.passengers_2025 - b.bulletin_passengers_2025) / b.bulletin_passengers_2025, 3) AS gap_pct,
  g.change_pct AS gold_change_vs_2019_pct,
  b.bulletin_change_vs_2019_pct
FROM bulletin_2025 b
JOIN gold g ON g.airport_code = b.airport_code
JOIN bronze_recount r ON r.airport_code = b.airport_code AND r.year = '2025'
ORDER BY b.bulletin_passengers_2025 DESC;

-- Comparison for all French airports
SELECT
  r.passengers AS bronze_recount_2025,
  g.passengers_2025 AS gold_2025,
  b.bulletin_passengers_2025,
  round(100 * (g.passengers_2025 - b.bulletin_passengers_2025) / b.bulletin_passengers_2025, 3) AS gap_pct,
  round(100 * (g.passengers_2025 / g.passengers_2019 - 1), 1) AS gold_change_vs_2019_pct,
  b.bulletin_change_vs_2019_pct
FROM (SELECT sum(passengers) AS passengers FROM bronze_recount WHERE year = '2025') r,
     (SELECT sum(passengers_2019) AS passengers_2019, sum(passengers_2025) AS passengers_2025 FROM gold) g,
     (SELECT * FROM bulletin_2025 WHERE airport_code = 'ALL') b;
