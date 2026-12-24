variable "cluster" {
  description = "EKS name"
  type        = string
}

variable "kms_key_arn" {
  description = "Optional EBS key"
  type        = string
  default     = null
}

variable "name" {
  description = "Stable resource identifier"
  type        = string
}

variable "role_arn" {
  description = "Node role"
  type        = string
}

variable "settings" {
  description = "Instance choices, scaling and optional schedules"

  type = object({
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
  })
}

variable "subnet_ids" {
  description = "Private subnet IDs across availability zones"
  type        = list(string)
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
