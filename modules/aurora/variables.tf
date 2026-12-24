# Database and engine
variable "name" {
  description = "Stable resource identifier"
  type        = string
}

variable "engine" {
  description = "postgres or mysql"
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Supported version for the selected engine"
  type        = string
  default     = null
}

variable "parameter_group" {
  description = "Engine-compatible custom parameter group for TLS and logs"
  type        = string
  default     = null
}

# Instance capacity
variable "instance_class" {
  description = "Compute class"
  type        = string
  default     = "db.r6g.large"
}

variable "instance_count" {
  description = "Writer plus readers"
  type        = number
  default     = 2
}

variable "serverless" {
  description = "Opt in after verifying engine, platform and region"

  type = object({
    min           = number
    max           = number
    idle_seconds  = optional(number, 1800)
    supports_zero = optional(bool, false)
  })

  default = null
}

# Networking and encryption
variable "subnet_group" {
  description = "Private subnet group name"
  type        = string
}

variable "zones" {
  description = "Availability zones for instance placement"
  type        = list(string)
  default     = []
}

variable "security_groups" {
  description = "Database security group IDs"
  type        = list(string)
}

variable "kms_key_arn" {
  description = "Storage key ARN or null for AWS managed key"
  type        = string
  default     = null
}

# Backups, recovery and deletion protection
variable "retention" {
  description = "Backup retention in days"
  type        = number
  default     = 7
}

variable "snapshot_id" {
  description = "Optional restore snapshot"
  type        = string
  default     = null
}

variable "restore_source" {
  description = "Restore latest restorable time from this identifier"
  type        = string
  default     = null
}

variable "protect" {
  description = "Protect deletion and require a final snapshot"
  type        = bool
  default     = true
}

# Maintenance, monitoring and tags
variable "maintenance_window" {
  description = "UTC maintenance window"
  type        = string
  default     = "sun:05:00-sun:06:00"
}

variable "monitoring_role_arn" {
  description = "Optional Enhanced Monitoring role"
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
