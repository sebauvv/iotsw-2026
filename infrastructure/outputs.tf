output "grafana_access_key" {
  value     = aws_iam_access_key.grafana_reader.id
  sensitive = false
}

output "grafana_secret_key" {
  value     = aws_iam_access_key.grafana_reader.secret
  sensitive = true
}
