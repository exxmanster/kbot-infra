variable "name" {
  type        = string
  default     = "kbot-dev"
  description = "Cluster name; the kubeconfig context is kind-<name>"
}

variable "node_image" {
  type        = string
  default     = "kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5"
  description = "Node image (the default of kind v0.33.0)"
}

variable "kubeconfig_path" {
  type        = string
  description = "Absolute path of the kubeconfig file to write"
}
