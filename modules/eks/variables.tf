# Cluster
variable "name" {
  description = "Stable resource identifier"
  type        = string
}

variable "kubernetes_version" {
  description = "Supported EKS minor version"
  type        = string
  default     = "1.35"
}

variable "addons" {
  description = "Add-on names and optional release versions"
  type        = map(string)

  default = {
    "vpc-cni"                = null
    "kube-proxy"             = null
    "coredns"                = null
    "eks-pod-identity-agent" = null
    "metrics-server"         = null
  }
}

# Networking and encryption
variable "subnet_ids" {
  description = "Private subnet IDs across availability zones"
  type        = list(string)
}

variable "public_cidrs" {
  description = "Explicit operator CIDRs, empty keeps private access only"
  type        = list(string)
  default     = []
}

variable "kms_key_arn" {
  description = "Optional customer KMS key with appropriate grants"
  type        = string
  default     = null
}

# Administrator and workload access
variable "admin_role_arn" {
  description = "Pre-existing platform administrator role"
  type        = string
}

variable "access" {
  description = "Scoped role bindings"

  type = map(object({
    role_arn   = string
    namespaces = list(string)
    edit       = optional(bool, false)
  }))

  default = {}
}

variable "pod_roles" {
  description = "Workload identities"

  type = map(object({
    namespace       = string
    service_account = string
    role_arn        = string
  }))

  default = {}
}

# Managed capacity
variable "node_groups" {
  description = "Named managed node groups"

  type = map(object({
    instance_types = list(string)
    capacity_type  = optional(string, "ON_DEMAND")
    ami_type       = optional(string, "AL2023_x86_64_STANDARD")
    disk_size      = optional(number, 50)

    min_size     = number
    max_size     = number
    desired_size = number

    labels = optional(map(string), {})
    taints = optional(list(object({
      key    = string
      value  = string
      effect = string
    })), [])

    max_unavailable = optional(number, 1)
    schedules = optional(map(object({
      cron     = string
      desired  = number
      timezone = string
    })), {})
    external_scaler = optional(bool, false)
  }))

  default = {
    "system" = {
      "instance_types" = ["m6i.large", "m6a.large"]
      "min_size"       = 2
      "max_size"       = 4
      "desired_size"   = 2
      "labels"         = { "workload" = "system" }
    }
  }
}

# Resource tags
variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
