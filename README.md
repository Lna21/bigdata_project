# French air traffic after Covid: winners and losers (1990–2025)

## Authors

- DENAIX Eléna
- MARQUER Maëlle

## Prerequisites

- An Onyxia account with a **vscode-pyspark** service (it includes `aws`, Python and Spark)
- The S3 `default` profile set up by Onyxia (check it with `aws configure list --profile 'default'`)

## Dataset

- **Name:** Trafic aérien commercial mensuel français – series ASP_APT (traffic per airport), DGAC
- **Dataset page:** https://www.data.gouv.fr/datasets/trafic-aerien-commercial-mensuel-francais-par-paire-daeroports-par-sens-depuis-1990
- **Selected file:** `ASP_APT_1990_2025.zip`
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

### 3. Download and unzip the raw data

Download `asp-apt-1990-2025.zip` from the direct download URL above, put it in a local `data/` folder (this folder is ignored by Git), then unzip it:

```bash
unzip data/asp-apt-1990-2025.zip -d data/apt
ls data/apt
```

### 4. Upload the raw data to S3

The 36 CSV files are uploaded unchanged (2.58 MB):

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

```bash
python src/exploration/inspect_apt.py
```
