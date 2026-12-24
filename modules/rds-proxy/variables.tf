variable "cluster" {
  description = "Cluster target instead of an instance"
  type        = bool
  default     = true
}

variable "engine" {
  description = "postgres or mysql"
  type        = string
  default     = "postgres"
}

variable "idle_timeout" {
  description = "Idle client timeout in seconds"
  type        = number
  default     = 900
}

variable "key_arn" {
  description = "KMS key used by the application secret"
  type        = string
  default     = null
}

variable "max_connections_percent" {
  description = "Proxy pool share of max_connections"
  type        = number
  default     = 75
}

variable "name" {
  description = "Stable resource identifier"
  type        = string
}

variable "secret_arn" {
  description = "Application user secret, never the admin secret"
  type        = string
}

variable "security_groups" {
  description = "Database security group IDs"
  type        = list(string)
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
