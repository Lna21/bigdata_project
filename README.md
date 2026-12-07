# Heatwaves in Paris (1950–2024)

## Authors

- DENAIX Eléna
- MARQUER Maëlle

## Prerequisites

- An Onyxia account with a **vscode-pyspark** service (it includes `aws`, `duckdb`, `uv`, Spark and `kubectl`)
- The S3 `default` profile set up by Onyxia (check it with `aws configure list --profile 'default'`)
- `uv` to install the Python dependencies (`uv sync`)

## Dataset

- **Name:** Données climatologiques de base – quotidiennes (Météo-France)
- **Dataset page:** https://www.data.gouv.fr/datasets/donnees-climatologiques-de-base-quotidiennes
- **Selected file:** `QUOT_departement_75_periode_1950-2024_RR-T-Vent.csv.gz`
- **Direct download URL :** https://meteofrance.s3.sbg.io.cloud.ovh.net/data/synchro_ftp/BASE/QUOT/Q_75_previous-1950-2024_RR-T-Vent.csv.gz
- **License:** Licence Ouverte / Open Licence version 2.0
- **Download date:** 06/12/2026
- **Size:** 3.8 Mo

## Problem statement
 
Has the number of very hot days in Paris increased since 1950? For each station and each year, we count the days with TX ≥ 30 °C, the nights with TN ≥ 20 °C, and the episodes of at least 3 hot days in a row. We then compare the periods 1961–1990 and 1995–2024.
 
## S3 paths
 
Bucket: `s3://$LAB_BUCKET_NAME/` (same as the Onyxia namespace `$KUBERNETES_NAMESPACE`)
 
| Layer | Prefix | Content |
|---|---|---|
| Bronze | `bronze/meteo/` | Raw Météo-France file, unchanged |
 
Processed data: to be completed.
 
## How to reproduce

### 1. Configure S3 access

From the Onyxia portal, open **Data Storage → S3 Profile Details**, copy the generated script and execute it in the terminal.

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
```

### 3. Upload the raw dataset to S3

Download the selected dataset and place it in a local `data/` folder.

```bash
aws s3 --profile 'default' cp \
data/Q_75_previous-1950-2024_RR-T-Vent.csv.gz \
"s3://$LAB_BUCKET_NAME/bronze/meteo/"
```

Verify the upload:

```bash
aws s3 --profile 'default' ls \
"s3://$LAB_BUCKET_NAME/bronze/meteo/"
```
