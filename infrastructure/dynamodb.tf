resource "aws_dynamodb_table" "sensor_readings" {
  name = "sensor_readings"
  # STRIDE D: PAY_PER_REQUEST auto-escala ante picos de trafico.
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
    # STRIDE D: TTL evita que la tabla crezca sin limite.
  }
}
