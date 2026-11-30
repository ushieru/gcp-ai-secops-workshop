# Prompt de Auditoría Cloud Security: Infraestructura como Código (Terraform) e IAM

Actúa como un **Principal Cloud Security Architect** certificado en Google Cloud Platform (GCP).
A continuación recibirás un artefacto de configuración de infraestructura (`main.tf` en Terraform o `iam_policy.json` con una política IAM de GCP).

Realiza una auditoría de seguridad estática exhaustiva siguiendo estrictamente esta estructura:

## 1. Resumen Ejecutivo de Riesgo
- Evalúa el nivel de riesgo general del artefacto (**CRÍTICO**, **ALTO**, **MEDIO**, **BAJO**).
- Resume en 3 líneas qué pasaría si esta configuración se despliega tal cual en un entorno de producción.

## 2. Tabla de Hallazgos de Seguridad
Presenta una tabla Markdown con las columnas:
`| ID | Recurso / Binding Afectado | Severidad | Vulnerabilidad Detectada | Estándar / CIS GCP Benchmark |`

## 3. Análisis Técnico de Impacto y Vectores de Explotación
Para cada hallazgo identificado:
- **Descripción técnica:** ¿Qué parámetro o permiso exacto es inseguro?
- **Escenario de ataque (Kill Chain):** ¿Cómo lo explotaría un atacante externo o un insider malicioso?
  - *Nota especial para Terraform (`main.tf`):* Analiza exposición pública de Cloud Storage (`allUsers`), reglas de firewall `0.0.0.0/0` en puertos de gestión (`22`, `3389`), exposición de Compute Engine (IP pública y `serial-port-enable`), abuso de roles primitivos (`roles/owner`) y exposición de Cloud SQL (`ipv4_enabled` y `0.0.0.0/0`).
  - *Nota especial para Políticas IAM (`iam_policy.json`):* Explica detalladamente las rutas de **Escalada de Privilegios (Privilege Escalation)** mediante *Service Account Impersonation* cuando un grupo amplio posee `roles/iam.serviceAccountTokenCreator`, `roles/iam.serviceAccountUser` (permiso `iam.serviceAccounts.actAs`) o `roles/iam.serviceAccountKeyAdmin` en un proyecto donde existe una Service Account con `roles/owner`, así como el riesgo de cuentas personales (`@gmail.com`) con `roles/resourcemanager.projectIamAdmin`.

## 4. Código Remediado bajo Principio de Least Privilege (Zero Trust)
Entrega el bloque de código completo y corregido (HCL de Terraform o JSON de IAM) aplicando las mejores prácticas de seguridad de Google Cloud:
- Prevención de acceso público (`public_access_prevention = "enforced"`, `uniform_bucket_level_access = true`).
- Acceso administrativo exclusivamente a través de **Identity-Aware Proxy (IAP)** (`35.235.240.0/20`), deshabilitando IP pública y puerto serial en VMs.
- Reemplazo de roles primitivos (`roles/owner`) por roles predefinidos granulares (*Least Privilege*).
- Configuración de Cloud SQL con IP privada, `ipv4_enabled = false` y `require_ssl = true`.
- En IAM: Eliminación de bindings en grupos amplios a nivel de proyecto y aplicación de condiciones IAM o bindings a nivel de recurso específico.
