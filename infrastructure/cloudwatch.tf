# STRIDE R: log group dedicado para auditoria de IoT Core.
# CLOUDWATCH LOG GROUP PARA IOT
resource "aws_cloudwatch_log_group" "iot_logs" {
  name              = "/aws/iot/rules"
  retention_in_days = 7
}
