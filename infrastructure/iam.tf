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

# IAM ROLE PARA IOT LOGGING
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
        "dynamodb:ExecuteStatement",
        "dynamodb:PartiQLSelect"
      ]
      Resource = aws_dynamodb_table.sensor_readings.arn
    }]
  })
}

resource "aws_iam_access_key" "grafana_reader" {
  user = aws_iam_user.grafana_reader.name
}
