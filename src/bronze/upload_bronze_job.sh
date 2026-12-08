# Bronze ingestion: creates the ConfigMaps and the Secret, runs the Job, then cleans up (lab 03)
# Run from the root of the project after README step 1: bash src/bronze/upload_bronze_job.sh

set -e

# The service account must be allowed to create Jobs and Secrets
kubectl auth can-i create jobs
kubectl auth can-i create secrets

# 1. One ConfigMap per decade: a ConfigMap is limited to 1 MiB, the 36 files weigh 2.58 MB
for decade in 199 200 201 202; do
  FROM_FILES=()
  for file in data/apt/ASP_APT_${decade}*.csv; do
    FROM_FILES+=(--from-file="$file")
  done
  kubectl create configmap "dgac-apt-${decade}0s" "${FROM_FILES[@]}"
done

# 2. S3 settings in a ConfigMap, credentials in a Secret (lab 03)
kubectl create configmap s3-config \
  --from-literal=AWS_ENDPOINT_URL="$S3_ENDPOINT_URL" \
  --from-literal=AWS_DEFAULT_REGION="$(aws configure get region --profile 'default')" \
  --from-literal=LAB_BUCKET_NAME="$LAB_BUCKET_NAME"

# Export the credentials of the profile into a temporary file, never print them
aws configure export-credentials --profile 'default' --format env-no-export \
  | grep -E '^AWS_(ACCESS_KEY_ID|SECRET_ACCESS_KEY|SESSION_TOKEN)=' > s3.env
kubectl create secret generic s3-credentials --from-env-file=s3.env
rm s3.env

# 3. Run the Job and print its logs (execution trace for the evidence folder)
kubectl apply -f k8s/job-upload-bronze.yaml
kubectl wait --for=condition=complete job/upload-bronze-dgac --timeout=120s
kubectl get job upload-bronze-dgac
kubectl logs job/upload-bronze-dgac

# 4. Check the result from the terminal
aws s3 --profile 'default' ls "s3://$LAB_BUCKET_NAME/bronze/dgac/"

# 5. Cleanup of the Kubernetes objects, the bronze files are kept
kubectl delete -f k8s/job-upload-bronze.yaml
kubectl delete configmap dgac-apt-1990s dgac-apt-2000s dgac-apt-2010s dgac-apt-2020s s3-config
kubectl delete secret s3-credentials