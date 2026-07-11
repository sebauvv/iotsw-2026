terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = "Ecomm-Seba"
}

# VARIABLES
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

# DYNAMODB
resource "aws_dynamodb_table" "sensor_readings" {
  name         = "sensor_readings"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "device_id"
  range_key    = "ts"

  attribute {
    name = "device_id"
    type = "S"
  }

  attribute {
    name = "ts"
    type = "N"
  }

  ttl {
    attribute_name = "expiry"
    enabled        = true
  }
}

# SNS
resource "aws_sns_topic" "water_alerts" {
  name = "water-quality-alerts"
}

resource "aws_sns_topic_subscription" "sms_alert" {
  topic_arn = aws_sns_topic.water_alerts.arn
  protocol  = "sms"
  endpoint  = var.alert_phone_number
}

# IAM ROLE PARA IOT RULES
resource "aws_iam_role" "iot_rules_role" {
  name = "iot-rules-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "iot.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "iot_rules_policy" {
  name = "iot-rules-policy"
  role = aws_iam_role.iot_rules_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["dynamodb:PutItem"]
        Resource = aws_dynamodb_table.sensor_readings.arn
      },
      {
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = aws_sns_topic.water_alerts.arn
      }
    ]
  })
}

# IOT RULE: GUARDAR TODO EN DYNAMODB (V2)
resource "aws_iot_topic_rule" "store_all" {
  name        = "store_sensor_data"
  enabled     = true
  sql         = "SELECT temperature, humidity, turbidity, ph, simulated, device as device_id, timestamp() as ts FROM 'iotswtest/pub'"
  sql_version = "2016-03-23"

  dynamodbv2 {
    role_arn = aws_iam_role.iot_rules_role.arn
    put_item {
      table_name = aws_dynamodb_table.sensor_readings.name
    }
  }
}

# IOT RULE: ALERTA SI HUMEDAD > UMBRAL ───
resource "aws_iot_topic_rule" "alert_humidity" {
  name        = "alert_high_humidity"
  enabled     = true
  sql         = "SELECT * FROM 'iotswtest/pub' WHERE humidity > ${var.humidity_threshold}"
  sql_version = "2016-03-23"

  sns {
    target_arn     = aws_sns_topic.water_alerts.arn
    role_arn       = aws_iam_role.iot_rules_role.arn
    message_format = "RAW"
  }
}

# IAM USER PARA GRAFANA
resource "aws_iam_user" "grafana_reader" {
  name = "grafana-dynamodb-reader"
}

resource "aws_iam_user_policy" "grafana_reader_policy" {
  name = "grafana-dynamodb-read"
  user = aws_iam_user.grafana_reader.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "dynamodb:Scan",
        "dynamodb:Query",
        "dynamodb:GetItem",
        "dynamodb:DescribeTable",
        "dynamodb:ExecuteStatement", # ← nuevo
        "dynamodb:PartiQLSelect"     # ← nuevo (lo que usa Grafana internamente)
      ]
      Resource = aws_dynamodb_table.sensor_readings.arn
    }]
  })
}

resource "aws_iam_access_key" "grafana_reader" {
  user = aws_iam_user.grafana_reader.name
}

output "grafana_access_key" {
  value     = aws_iam_access_key.grafana_reader.id
  sensitive = false
}

output "grafana_secret_key" {
  value     = aws_iam_access_key.grafana_reader.secret
  sensitive = true
}

# CLOUDWATCH LOG GROUP PARA IOT
resource "aws_cloudwatch_log_group" "iot_logs" {
  name              = "/aws/iot/rules"
  retention_in_days = 7
}

resource "aws_iam_role" "iot_logging_role" {
  name = "iot-logging-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "iot.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "iot_logging_policy" {
  name = "iot-logging-policy"
  role = aws_iam_role.iot_logging_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ]
      Resource = "*"
    }]
  })
}

resource "aws_iot_logging_options" "main" {
  default_log_level = "ERROR"
  role_arn          = aws_iam_role.iot_logging_role.arn
}
