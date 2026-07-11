variable "aws_region" {
  type    = string
  default = "us-east-2"
}

variable "alert_phone_number" {
  type = string
}

variable "humidity_threshold" {
  type    = number
  default = 80
}
