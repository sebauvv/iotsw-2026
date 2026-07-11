resource "aws_sns_topic" "water_alerts" {
  name = "water-quality-alerts"
}

resource "aws_sns_topic_subscription" "sms_alert" {
  topic_arn = aws_sns_topic.water_alerts.arn
  protocol  = "sms"
  endpoint  = var.alert_phone_number
}
