variable "aws_region" {
  type    = string
  default = "us-east-2"
}

variable "alert_phone_number" {
  # STRIDE I: telefono en tfvars (no en el codigo fuente).
  type = string
}

variable "humidity_threshold" {
  type    = number
  default = 80
}
