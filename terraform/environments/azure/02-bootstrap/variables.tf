variable "argocd_chart_version" {
  description = "Pinned argo/argo-cd chart version (same as the local cluster)."
  type        = string
  default     = "10.20.12"
}

variable "argocd_apps_chart_version" {
  description = "Pinned argo/argocd-apps chart version."
  type        = string
  default     = "2.0.10"
}

variable "gitops_repo_url" {
  description = "GitOps repository URL."
  type        = string
  default     = "https://github.com/ouma-bg/Gitops-Platform-Config.git"
}

variable "gitops_revision" {
  description = "Revision tracked by the root Application."
  type        = string
  default     = "feat/azure-deployment"
}

variable "enable_monitoring_secret" {
  description = "Enable only with the optional monitoring profile; generates a new Grafana secret instead of reusing local sealed data."
  type        = bool
  default     = false
}
