output "kubeconfig" {
  value       = module.kind_cluster.kubeconfig_path
  description = "export KUBECONFIG=<this path> to reach the cluster"
}

output "flux_repository" {
  value = "https://github.com/${var.GITHUB_OWNER}/${var.FLUX_GITHUB_REPO}/tree/main/${var.FLUX_PATH}"
}
