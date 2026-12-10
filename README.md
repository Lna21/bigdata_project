# French air traffic after Covid: winners and losers (1990–2025)

## Authors

- DENAIX Eléna
- MARQUER Maëlle

## Prerequisites

- An Onyxia account with a **vscode-pyspark** service (it includes `aws`, `kubectl`, `uv`, `duckdb`, Python and PySpark)
- The S3 `default` profile set up by Onyxia (check it with `aws configure list --profile 'default'`)
- Kubernetes rights to create Jobs, ConfigMaps and Secrets (check it with `kubectl auth can-i create jobs`)

## Dataset

- **Name:** Trafic aérien commercial mensuel français – series ASP_APT (traffic per airport), DGAC
- **Dataset page:** https://www.data.gouv.fr/datasets/trafic-aerien-commercial-mensuel-francais-par-paire-daeroports-par-sens-depuis-1990
- **Selected file:** `asp-apt-1990-2025.zip`
- **Direct download URL:** https://static.data.gouv.fr/resources/trafic-aerien-commercial-mensuel-francais-par-paire-daeroports-par-sens-depuis-1990/20260731-122942/asp-apt-1990-2025.zip
- **License:** Licence Ouverte / Open Licence version 2.0
- **Download date:** 07/12/2026
- **Size:** 2.46 Mo uncompressed, 839.6 Ko as a zip

## Problem statement

Has French air traffic recovered from Covid, and which airports won or lost? We compare monthly passenger traffic of every French airport between 2019 and 2025, within the long-term trend since 1990. We check our results against the official DGAC statistical bulletin.

## S3 paths

Bucket: `s3://$LAB_BUCKET_NAME/` (same as the Onyxia namespace `$KUBERNETES_NAMESPACE`)

| Layer | Prefix | Content |
|---|---|---|
| Bronze | `bronze/dgac/` | Raw DGAC files `ASP_APT_1990.csv` to `ASP_APT_2025.csv`, unchanged |
| Silver | `silver/dgac/airport_traffic.parquet` | One row per airport and month, typed and cleaned (dbt + DuckDB) |
| Gold | `gold/dgac/airport_yearly.parquet` | Traffic and rank of each airport per year |
| Gold | `gold/dgac/national_monthly.parquet` | Passengers of all French airports per month, recovery rate compared with 2019 |
| Gold | `gold/dgac/airport_recovery.parquet` | 2025 traffic of each airport compared with 2019 (answer to the research question) |

## How to reproduce

### 1. Configure S3 access

From the Onyxia portal, open **Data Storage → S3 Profile Details**, select **AWS CLI / shared profile**, copy the generated script and execute it in the terminal.

Verify the profile:

```bash
aws configure list --profile 'default'
```

Set the S3 endpoint and bucket name:

```bash
export S3_ENDPOINT_URL=$(
  aws configure get endpoint_url --profile 'default' \
  || echo "https://$AWS_S3_ENDPOINT"
)

export LAB_BUCKET_NAME="$KUBERNETES_NAMESPACE"
```

If an `ExpiredToken` error occurs, rerun the S3 Profile Details script or restart the Onyxia service.

### 2. Clone the repository

```bash
git clone https://github.com/Lna21/bigdata_project.git
cd bigdata_project
uv sync
```

### 3. Download and unzip the raw data

Download `asp-apt-1990-2025.zip` from the direct download URL above, put it in a local `data/` folder (this folder is ignored by Git), then unzip it:

```bash
unzip data/asp-apt-1990-2025.zip -d data/apt
ls data/apt
```

### 4. Upload the raw data to S3 (Kubernetes Job)

A Kubernetes Job uploads the 36 CSV files unchanged (2.46 MB) to the bronze layer, in about 90 s:

```bash
bash src/bronze/upload_bronze_job.sh
```

The Job needs `limits.cpu: 1000m` and `requests.memory: 128Mi`. Check the quota with `kubectl describe resourcequota` and stop unused services if needed (`kubectl scale deployment <name> --replicas=0`).

Without Kubernetes rights, upload the files from the terminal:

```bash
aws s3 --profile 'default' cp data/apt/ \
"s3://$LAB_BUCKET_NAME/bronze/dgac/" --recursive
```

Verify the upload:

```bash
aws s3 --profile 'default' ls \
"s3://$LAB_BUCKET_NAME/bronze/dgac/"
```

### 5. Explore the raw data

Spark (lab 07):

```bash
python src/bronze/inspect_apt.py
```

DuckDB (lab 04): create the `init.sql` file with the bucket name (ignored by Git), then run the quality checks:

```bash
cat > init.sql <<SQL
SET VARIABLE bucket = 's3://$LAB_BUCKET_NAME';
SET TimeZone = 'UTC';
SQL
duckdb -init init.sql -c ".read src/bronze/explore_bronze.sql"
```

### 6. Silver and gold layers (dbt + DuckDB)

```bash
cd src/dgac_dbt
uv run dbt debug
uv run dbt build
cd ../..
```

### 7. Export to S3 (Parquet)

```bash
duckdb -readonly src/dgac_dbt/dgac.duckdb -init init.sql -c ".read src/silver/export_silver.sql"
duckdb -readonly src/dgac_dbt/dgac.duckdb -init init.sql -c ".read src/gold/export_gold.sql"
```

Verify the export:

```bash
aws s3 --profile 'default' ls "s3://$LAB_BUCKET_NAME/" --recursive | grep -E "silver/dgac|gold/dgac"
```

### 8. Verification

```bash
duckdb -init init.sql -c ".read src/gold/verify_results.sql"
```

### 9. Measurements

```bash
bash src/silver/benchmark.sh
```

### Restart

Every step overwrites its own outputs and can be run again.

If DuckDB or dbt fails with `InvalidAccessKeyId`, rerun the S3 Profile Details script. If the problem persists, restart the Onyxia service and repeat the setup steps from the beginning.

If the bronze script stops before the end, delete the Kubernetes objects before running it again:

```bash
kubectl delete -f k8s/job-upload-bronze.yaml --ignore-not-found
kubectl delete configmap dgac-apt-1990s dgac-apt-2000s dgac-apt-2010s dgac-apt-2020s s3-config --ignore-not-found
kubectl delete secret s3-credentials --ignore-not-found
```

To rebuild the project outputs from scratch:

```bash
aws s3 --profile 'default' rm "s3://$LAB_BUCKET_NAME/silver/dgac/" --recursive
aws s3 --profile 'default' rm "s3://$LAB_BUCKET_NAME/gold/dgac/" --recursive
rm -f src/dgac_dbt/dgac.duckdb
```

## Repository structure

```text
bigdata_project
├── README.md, pyproject.toml, uv.lock, .gitignore
├── docs/        # project instructions
├── evidence/    # numbered screenshots 01_..., 02_...
├── k8s/         # Kubernetes Job for bronze ingestion
└── src/
    ├── bronze/    # bronze loading and exploration with Spark and DuckDB
    ├── silver/    # dbt/DuckDB export to Silver Parquet
    ├── gold/      # Gold Parquet export and DGAC bulletin verification
    └── dgac_dbt/  # dbt project: bronze source, Silver and Gold models, tests
```
