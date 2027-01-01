# Local Kubernetes cluster in Docker for development and tests.
#
# Based on github.com/den-vasyliev/tf-kind-cluster, with two changes:
# - the kubeconfig goes to kubeconfig_path instead of ~/.kube/config, so the
#   cluster does not touch the contexts you already have;
# - the node image is pinned, so every run gets the same Kubernetes version.

terraform {
  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.13"
    }
  }
}

resource "kind_cluster" "this" {
  name            = var.name
  node_image      = var.node_image
  kubeconfig_path = var.kubeconfig_path
  wait_for_ready  = true
}
