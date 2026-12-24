# Database and engine
variable "name" {
  description = "Stable resource identifier"
  type        = string
}

variable "environment" {
  description = "dev, stage or prod"
  type        = string
}

variable "deployment_type" {
  description = "rds or aurora"
  type        = string
  default     = "rds"
}

variable "engine" {
  description = "postgres or mysql"
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Engine release to use"
  type        = string
}

variable "family" {
  description = "Parameter group family matching engine major and topology"
  type        = string
}

# Topology and capacity
variable "topology" {
  description = "RDS single, standby or cluster"
  type        = string
  default     = "standby"
}

variable "instance_class" {
  description = "Provisioned class"
  type        = string
  default     = "db.r6g.large"
}

variable "instance_count" {
  description = "Number of Aurora instances"
  type        = number
  default     = 2
}

variable "serverless" {
  description = "Optional Aurora capacity"

  type = object({
    min           = number
    max           = number
    idle_seconds  = optional(number, 1800)
    supports_zero = optional(bool, false)
  })

  default = null
}

# Networking
variable "vpc_id" {
  description = "Existing VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs across availability zones"
  type        = list(string)
}

variable "zones" {
  description = "Zones in subnet order"
  type        = list(string)
}

variable "client_security_groups" {
  description = "Allowed client security group IDs"
  type        = list(string)
  default     = []
}

# Encryption and proxy credentials
variable "kms_key_arn" {
  description = "Optional KMS encryption key"
  type        = string
  default     = null
}

variable "proxy_secret_arn" {
  description = "Enable proxy using a separate application secret"
  type        = string
  default     = null
}

# Monitoring and tags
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
