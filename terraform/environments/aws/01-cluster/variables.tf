variable "region" {
  description = "AWS Region. Confirm allowed regions in your Learner Lab instructions."
  type        = string
  default     = "us-east-1"
}

variable "academy_account_id" {
  description = "Required account ID verified in the current AWS Academy sandbox. Prevents using another AWS account."
  type        = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.academy_account_id))
    error_message = "Supply the verified 12-digit AWS Academy account ID."
  }
}

variable "persistent_environment_confirmed" {
  description = "True only after verifying an authorized academic environment that preserves EC2/EBS between sessions and covers the defence date. Never enable for the Cloud Developing sandbox."
  type        = bool
  default     = false
  validation {
    condition     = var.persistent_environment_confirmed
    error_message = "Deployment blocked: a persistent, institution-authorized academic AWS environment has not been verified. The temporary Cloud Developing sandbox is excluded."
  }
}

variable "cluster_name" {
  description = "Name prefix of every resource and of the kubeconfig file."
  type        = string
  default     = "gitops-aws"
}

variable "instance_type" {
  description = "EC2 type. Confirm permitted instance types in your Learner Lab."
  type        = string
  default     = "t3.small"
}

variable "agent_count" {
  description = "k3s agents (workers) next to the server node."
  type        = number
  default     = 1
  validation {
    condition     = var.agent_count >= 1 && var.agent_count <= 2 && floor(var.agent_count) == var.agent_count
    error_message = "Use one or two workers for the initial lab deployment."
  }
}

variable "instance_profile" {
  description = "Pre-created instance profile: the sandbox forbids creating IAM roles."
  type        = string
  default     = "LabInstanceProfile"
}

variable "k3s_version" {
  description = "k3s release installed on every node (https://github.com/k3s-io/k3s/releases)."
  type        = string
  default     = "v1.37.4+k3s1"
}

variable "kubeconfig_path" {
  description = "Where the cluster's kubeconfig is written on this machine."
  type        = string
  default     = "~/.kube/gitops-aws"
}
