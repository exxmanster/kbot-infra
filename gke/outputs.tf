output "cluster_name" {
  value = module.gke_cluster.name
}

output "flux_repository" {
  value = "https://github.com/${var.GITHUB_OWNER}/${var.FLUX_GITHUB_REPO}/tree/main/${var.FLUX_PATH}"
}
