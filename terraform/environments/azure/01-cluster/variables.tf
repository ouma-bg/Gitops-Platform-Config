variable "subscription_id" {
  description = "Verified Azure for Students subscription ID; never a PAYG subscription."
  type        = string
}

variable "tenant_id" {
  description = "Tenant of the verified student subscription."
  type        = string
}

variable "students_offer_verified" {
  description = "Set true only after confirming the Students offer, remaining credits, expiry, spending limit On and no payment method/PAYG conversion."
  type        = bool
  default     = false
  validation {
    condition     = var.students_offer_verified
    error_message = "STOP: Azure for Students eligibility, balance, expiry and spending limit must be verified before planning."
  }
}

variable "location" {
  description = "Provisional region; confirm subscription policy, SKU availability and quota first."
  type        = string
  default     = "spaincentral"
}

variable "cluster_name" {
  type    = string
  default = "gitops-azure"
}

variable "vm_size" {
  description = "B2s (4 GiB) lean starting point; B2ms (8 GiB) candidate for measured add-ons. Verify quota and prices."
  type        = string
  default     = "Standard_B4as_v2"
}

variable "node_count" {
  description = "One server by default to preserve credit; extra workers only after a new approved plan."
  type        = number
  default     = 1
  validation {
    condition     = contains([1, 2, 3], var.node_count)
    error_message = "Use one to three nodes in the academic profile."
  }
}

variable "admin_cidr" {
  description = "Explicit administrator IPv4 /32 for SSH only; Kubernetes API stays private."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32")
    error_message = "Supply the administrator IPv4 address with /32; world access is forbidden."
  }
}

variable "ssh_public_key" {
  description = "Dedicated local public SSH key only. Never pass a private key."
  type        = string
  validation {
    condition     = startswith(var.ssh_public_key, "ssh-ed25519 ") || startswith(var.ssh_public_key, "ssh-rsa ")
    error_message = "Supply an OpenSSH public key."
  }
}

variable "k3s_version" {
  type    = string
  default = "v1.37.4+k3s1"
}

variable "kubeconfig_path" {
  type    = string
  default = "~/.kube/gitops-azure"
}
