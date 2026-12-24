variable "name" {

  description = "Stable resource identifier"
  type        = string
}

variable "cidr" {

  description = "Non-overlapping private /16"
  type        = string
  default     = "10.20.0.0/16"
}

variable "zones" {

  description = "Ordered list of 2-3 AZs"
  type        = list(string)
}

variable "nat_mode" {

  description = "single, per_az or none"
  type        = string
  default     = "per_az"
}

variable "flow_log_bucket_arn" {

  description = "S3 destination ARN, required for production example"
  type        = string
  default     = null
}

variable "interface_endpoints" {

  description = "Optional service suffixes e.g. ecr.api, ecr.dkr, logs, sts, eks-auth"
  type        = set(string)
  default     = []
}

variable "tags" {

  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
