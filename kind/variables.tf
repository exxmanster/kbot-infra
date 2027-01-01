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
  description = "GitHub repository for the Flux manifests; Terraform creates it"
}

variable "FLUX_PATH" {
  type        = string
  default     = "clusters/kind"
  description = "Directory of this cluster in the Flux repository"
}

variable "KIND_CLUSTER_NAME" {
  type        = string
  default     = "kbot-dev"
  description = "Name of the kind cluster"
}
