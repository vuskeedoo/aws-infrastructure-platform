variable "context" {

  description = "Workload tag values"
  type        = map(string)
}

variable "extra" {

  description = "Additional non-reserved resource tags"
  type        = map(string)
  default     = {}
}

variable "policy" {

  description = "Override the default tag YAML path"
  type        = string
  default     = null
}
