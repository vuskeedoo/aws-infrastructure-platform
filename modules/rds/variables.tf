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
variable "topology" {
  description = "single, standby or cluster"
  type        = string
  default     = "standby"
}

variable "instance_class" {
  description = "Compute class"
  type        = string
  default     = "db.r6g.large"
}

variable "storage_gib" {
  description = "Initial gp3 volume size"
  type        = number
  default     = 100
}

variable "max_storage_gib" {
  description = "Maximum instance storage"
  type        = number
  default     = 500
}

# Networking and encryption
variable "subnet_group" {
  description = "Private subnet group name"
  type        = string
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

variable "backup_region" {
  description = "Optional supported cross-region automated backup replication destination"
  type        = string
  default     = null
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
