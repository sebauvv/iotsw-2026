# STRIDE T: la regla solo puede PutItem (politica de iot_rules_role).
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

# STRIDE S+D: el WHERE filtra mensajes -> evita alertas falsas y flood de SMS.
# IOT RULE: ALERTA SI HUMEDAD > UMBRAL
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

# STRIDE R: deja trazabilidad de la actividad de las IoT Rules en CloudWatch (default ERROR).
resource "aws_iot_logging_options" "main" {
  default_log_level = "ERROR"
  role_arn          = aws_iam_role.iot_logging_role.arn
}
