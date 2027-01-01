# Production environment: GKE cluster with Flux.
#
#   GKE cluster (module tf-google-gke-cluster) ──► Flux ──► <FLUX_GITHUB_REPO>/clusters/gke
#
# State is kept in Google Cloud Storage (backend.tf). The Flux repository is the
# one kind/ creates; this cluster gets its own deploy key and its own directory.

terraform {
  required_version = ">= 1.6"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.35"
    }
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

module "gke_cluster" {
  source           = "github.com/exxmanster/tf-google-gke-cluster"
  GOOGLE_REGION    = var.GOOGLE_REGION
  GOOGLE_PROJECT   = var.GOOGLE_PROJECT
  GKE_NUM_NODES    = var.GKE_NUM_NODES
  GKE_MACHINE_TYPE = var.GKE_MACHINE_TYPE
}

module "tls_private_key" {
  source    = "github.com/den-vasyliev/tf-hashicorp-tls-keys"
  algorithm = "ECDSA"
}

provider "github" {
  owner = var.GITHUB_OWNER
  token = var.GITHUB_TOKEN
}

data "github_repository" "flux" {
  name = var.FLUX_GITHUB_REPO
}

resource "github_repository_deploy_key" "flux" {
  title      = "flux-gke-${module.gke_cluster.name}"
  repository = data.github_repository.flux.name
  key        = module.tls_private_key.public_key_openssh
  read_only  = false
}

provider "flux" {
  kubernetes = {
    host                   = module.gke_cluster.config_host
    token                  = module.gke_cluster.config_token
    cluster_ca_certificate = module.gke_cluster.config_ca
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
  depends_on = [github_repository_deploy_key.flux]

  path = var.FLUX_PATH
}
