variable "cluster" {
  description = "EKS cluster name"
  type        = string
}

variable "addon_version" {
  description = "Validated add-on version"
  type        = string
  default     = null
}

variable "retention" {
  description = "Log retention in days"
  type        = number
  default     = 30
}

variable "kms_key_arn" {
  description = "Optional Logs customer key"
  type        = string
  default     = null
}

variable "thresholds" {
  description = "Percent thresholds"
  type        = map(number)
  default     = { "node_cpu_utilization" = 85, "node_memory_utilization" = 90 }
}

variable "sns_key_arn" {
  description = "Customer-managed key permitting CloudWatch alarms to publish encrypted notifications"
  type        = string
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
