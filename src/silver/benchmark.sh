# Run this script with Bash

# Measurements used in the report to justify the technical choices (README, step 9).
# CSV (bronze) against Parquet (silver) for the same query, with DuckDB
# (lab 04, "CSV vs. Parquet at scale").
# Run from the root of the project, after the previous steps of the README.

for query in \
  "FROM read_csv(getvariable('bucket') || '/bronze/dgac/ASP_APT_*.csv', delim = ';', header = true, all_varchar = true) SELECT left(ANMOIS, 4) AS year, sum(cast(APT_PAX_dep AS bigint) + cast(APT_PAX_arr AS bigint) + cast(APT_PAX_tr AS bigint)) GROUP BY year" \
  "FROM read_parquet(getvariable('bucket') || '/silver/dgac/airport_traffic.parquet') SELECT year, sum(passengers_total) GROUP BY year"
do
  echo "$query"
  duckdb -init init.sql \
  -c "SET enable_external_file_cache = false; EXPLAIN ANALYZE $query" \
  2>/dev/null | grep -E 'in:|#GET|Total Time'
done

# Size of the bronze files against the size of the silver Parquet file
aws s3 --profile 'default' ls "s3://$LAB_BUCKET_NAME/bronze/dgac/"
aws s3 --profile 'default' ls "s3://$LAB_BUCKET_NAME/silver/dgac/"
