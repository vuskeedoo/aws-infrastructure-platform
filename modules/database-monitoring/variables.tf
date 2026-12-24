variable "identifier" {
  description = "RDS instance identifier"
  type        = string
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

variable "thresholds" {
  description = "Metric alarm thresholds"
  type        = map(number)

  default = {
    "CPUUtilization"      = 85
    "DatabaseConnections" = 400
    "FreeableMemory"      = 536870912
    "ReadLatency"         = 0.05
    "WriteLatency"        = 0.05
  }
}

variable "topic_arn" {
  description = "Notification topic ARN"
  type        = string
}
