# Terraform state lives in a Google Cloud Storage bucket, not in the repository:
# the state holds the cluster credentials and the Flux deploy key.
#
# Create the bucket once (versioning keeps older states):
#   gcloud storage buckets create gs://kbot-tfstate-exxmanster --location=us-central1 --uniform-bucket-level-access
#   gcloud storage buckets update gs://kbot-tfstate-exxmanster --versioning

terraform {
  backend "gcs" {
    bucket = "kbot-tfstate-exxmanster"
    prefix = "terraform/state"
  }
}
