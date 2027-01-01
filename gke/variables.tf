variable "GOOGLE_PROJECT" {
  type        = string
  description = "GCP project ID"
}

variable "GOOGLE_REGION" {
  type        = string
  default     = "us-central1-c"
  description = "GCP zone or region of the cluster"
}

variable "GKE_NUM_NODES" {
  type        = number
  default     = 2
  description = "Number of nodes in the node pool"
}

variable "GKE_MACHINE_TYPE" {
  type        = string
  default     = "e2-medium"
  description = "Machine type of the nodes"
}

variable "GITHUB_OWNER" {
  type        = string
  default     = "exxmanster"
  description = "GitHub account that owns the Flux repository"
}

variable "GITHUB_TOKEN" {
  type        = string
  sensitive   = true
  description = "GitHub token with the repo scope, used by Terraform only (export TF_VAR_GITHUB_TOKEN)"
}

variable "FLUX_GITHUB_REPO" {
  type        = string
  default     = "flux-gitops"
  description = "Existing GitHub repository with the Flux manifests"
}

variable "FLUX_PATH" {
  type        = string
  default     = "clusters/gke"
  description = "Directory of this cluster in the Flux repository"
}
