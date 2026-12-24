variable "cluster" {

  description = "Existing EKS name"
  type        = string
}

variable "chart_version" {

  description = "Matching chart and CRD version"
  type        = string
  default     = "1.15.5"
}

variable "tags" {

  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
