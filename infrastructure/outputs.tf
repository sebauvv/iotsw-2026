output "grafana_access_key" {
  value     = aws_iam_access_key.grafana_reader.id
  sensitive = false
}

output "grafana_secret_key" {
  value = aws_iam_access_key.grafana_reader.secret
  # STRIDE I: sensitive = true evita que el secret se imprima en logs de plan/apply.
  sensitive = true
}
