# STRIDE S: solo el rol iot_rules_role puede publicar (politica en iam.tf).
# STRIDE R: SNS registra publicadores en CloudTrail.
resource "aws_sns_topic" "water_alerts" {
  name = "water-quality-alerts"
}

# STRIDE I: endpoint via variable, no hardcoded en el codigo.
resource "aws_sns_topic_subscription" "sms_alert" {
  topic_arn = aws_sns_topic.water_alerts.arn
  protocol  = "sms"
  endpoint  = var.alert_phone_number
}
