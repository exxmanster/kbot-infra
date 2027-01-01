# Test environment: the same Flux setup as gke/, on a local kind cluster.
#
#   kind cluster ──► Flux (flux-system) ──► GitHub repository <FLUX_GITHUB_REPO>
#                                           └─ clusters/kind: what this cluster runs
#
# Flux reads and writes the repository over SSH with its own deploy key, so no
# GitHub token ends up in the cluster. The token is used only by Terraform to
# create the repository and the deploy key.

terraform {
  required_version = ">= 1.6"

  required_providers {
    flux = {
      source  = "fluxcd/flux"
      version = "~> 1.10"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

module "kind_cluster" {
  source          = "../modules/kind-cluster"
  name            = var.KIND_CLUSTER_NAME
  kubeconfig_path = abspath("${path.root}/kubeconfig")
}

module "tls_private_key" {
  source    = "github.com/den-vasyliev/tf-hashicorp-tls-keys"
  algorithm = "ECDSA"
}

module "github_repository" {
  source                   = "github.com/den-vasyliev/tf-github-repository"
  github_owner             = var.GITHUB_OWNER
  github_token             = var.GITHUB_TOKEN
  repository_name          = var.FLUX_GITHUB_REPO
  repository_visibility    = "public"
  public_key_openssh       = module.tls_private_key.public_key_openssh
  public_key_openssh_title = "flux-${var.KIND_CLUSTER_NAME}"
}

provider "flux" {
  kubernetes = {
    host                   = module.kind_cluster.endpoint
    client_certificate     = module.kind_cluster.client_certificate
    client_key             = module.kind_cluster.client_key
    cluster_ca_certificate = module.kind_cluster.cluster_ca_certificate
  }
  git = {
    url    = "ssh://git@github.com/${var.GITHUB_OWNER}/${var.FLUX_GITHUB_REPO}.git"
    branch = "main"
    ssh = {
      username    = "git"
      private_key = module.tls_private_key.private_key_pem
    }
  }
}

resource "flux_bootstrap_git" "this" {
  depends_on = [module.github_repository]

  path = var.FLUX_PATH

  # Keep the manifests in Git when the test cluster is destroyed.
  delete_git_manifests = false
}
