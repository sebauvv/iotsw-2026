# Sistema de monitoreo de la calidad del agua - Infraestructura IOT

Infraestructura como código en AWS para un sistema IoT de monitoreo de sensores (temperatura, humedad, turbidez, pH) para la calidad del agua. Los datos llegan por MQTT a AWS IoT Core, se persisten en DynamoDB y Grafana los visualiza. Las alertas de humedad elevada se envían por SMS vía SNS.

## Estructura del repositorio

```
terraform/
├── README.md
└── infrastructure/
    ├── provider.tf          # Terraform + provider AWS
    ├── variables.tf         # Variables de entrada
    ├── outputs.tf           # Outputs (access key Grafana)
    ├── dynamodb.tf          # Tabla sensor_readings
    ├── sns.tf               # Topic de alertas + suscripción SMS
    ├── iot.tf               # IoT Topic Rules + logging
    ├── iam.tf               # Roles IoT + usuario Grafana
    ├── cloudwatch.tf        # Log group para auditoría
    ├── terraform.tfvars     # Valores de las variables
    └── .terraform.lock.hcl  # Lock file de providers
```

Los archivos se dividen por servicio siguiendo la convención de Terraform: configuración, variables, outputs, y un archivo por recurso o grupo de recursos relacionados.

## Flujo de datos

```
Device (MQTT) -> IoT Core -> Topic Rule store_all -> DynamoDB
                           -> Topic Rule alert_humidity -> SNS -> SMS
                                             -> CloudWatch Logs (auditoría)
Grafana -> IAM User (access key) -> DynamoDB (solo lectura)
```

## Modelo de Amenazas STRIDE

Se aplicó el framework STRIDE para identificar qué amenazas mitiga la configuración actual de Terraform y dónde se evidencia cada principio en el código.

- **S (Spoofing)** - Suplantación de identidad.
- **T (Tampering)** - Alteración de datos.
- **R (Repudiation)** - Falta de trazabilidad / no repudio.
- **I (Information Disclosure)** - Divulgación de información.
- **D (Denial of Service)** - Denegación de servicio.
- **E (Elevation of Privilege)** - Escalada de privilegios.

### Mapeo STRIDE

| Principio | Cómo se cumple | Ubicación |
|---|---|---|
| **S** | Trust policy restringe a `iot.amazonaws.com` como único Principal capaz de asumir los roles `iot_rules_role` y `iot_logging_role`. Usuario Grafana tiene identidad dedicada, separada del servicio IoT. | `iam.tf:1-3`, `iam.tf:36-37`, `iam.tf:70-71` |
| **T** | Grafana solo tiene acciones de lectura (`Scan`, `Query`, `GetItem`, etc.); la única escritura a DynamoDB la hace el rol `iot_rules_role` con `PutItem` (sin `Update`/`Delete`). El `SELECT` de `store_all` filtra explícitamente los campos persistidos. | `iam.tf:75-77`, `iam.tf:15-16`, `iot.tf:1-2` |
| **R** | `aws_iot_logging_options` envía eventos de IoT Core a CloudWatch. `aws_cloudwatch_log_group` dedicado retiene los logs. SNS registra publicadores en CloudTrail. | `iot.tf:30`, `cloudwatch.tf:1-2`, `sns.tf:1-3` |
| **I** | Output `grafana_secret_key` con `sensitive = true`. Permisos de Grafana acotados al ARN de una sola tabla. Endpoint SMS y teléfono definidos por variable, no hardcoded. | `outputs.tf:7-8`, `iam.tf:75-77`, `sns.tf:8`, `variables.tf:3-4` |
| **D** | DynamoDB en `PAY_PER_REQUEST` (auto-escala ante picos). TTL habilitado para evitar crecimiento ilimitado de la tabla. El `WHERE` de `alert_humidity` evita flood de SMS. | `dynamodb.tf:3`, `dynamodb.tf:18`, `iot.tf:16-17` |
| **E** | Cada identidad tiene una política separada con el mínimo privilegio necesario: `iot_rules_role` (PutItem + Publish), `iot_logging_role` (logs:*), `grafana_reader` (solo lectura). Ninguna tiene permisos de admin ni `*` en acciones de escritura. | `iam.tf` (todos los recursos) |

## Comandos

```bash
cd infrastructure
terraform init
terraform plan
terraform apply
```
