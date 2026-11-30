# Prompt de Respuesta a Incidentes (DFIR) y Triaje de Cloud Audit Logs

Actúa como un **Lead Cloud Incident Responder (Blue Team / DFIR)** especialista en Google Cloud Platform y en la matriz **MITRE ATT&CK® for Enterprise (Cloud Matrix)**.

Se te ha entregado un lote de 12 eventos extraídos de **GCP Cloud Audit Logs** (`cloud_audit_logs.json`) del proyecto productivo `finanzas-corp-prod`. Analiza la telemetría forense y genera un **Reporte Oficial de Respuesta a Incidentes** con las siguientes secciones:

## 1. Resumen Ejecutivo del Incidente (Executive Brief)
- **Paciente Cero (Identidad Inicial Comprometida):** Email exacto de la Service Account e ID de la llave (`serviceAccountKeyName`) utilizada inicialmente.
- **Indicadores de Compromiso (IoCs):** Dirección IP legítima de referencia vs. dirección IP maliciosa del atacante, User-Agents sospechosos (`curl`, `gcloud-python-custom`, `rclone`), llaves creadas, reglas de firewall e instancias desplegadas.
- **Identidad Privilegiada Abusada (Pivot / Escalation Target):** Cuenta de servicio de alto privilegio comprometida durante la intrusión.
- **Impacto Confirmado (Blast Radius):** Qué archivos exactos y cuántos bytes fueron exfiltrados del bucket PCI, y qué recursos de cómputo/red fueron desplegados.

## 2. Reconstrucción Cronológica y Mapeo a MITRE ATT&CK for Cloud
Construye una tabla cronológica detallada para los 12 eventos con el formato:
`| # | Timestamp (UTC) | Principal / Actor | MethodName | Fase de la Intrusión | Táctica y Técnica MITRE ATT&CK (ID + Nombre) | Resumen Forense |`

Asegúrate de identificar y mapear explícitamente las fases de:
1. **Baseline legítimo vs. Anomalía inicial** (cambio de IP y User-Agent).
2. **Discovery / Reconocimiento** (`storage.buckets.list`, `ListServiceAccounts`, `GetIamPolicy`).
3. **Acceso Denegado inicial** (`PERMISSION_DENIED` al intentar leer el bucket PCI).
4. **Privilege Escalation** (`google.iam.admin.v1.SetIamPolicy` inyectando `roles/iam.serviceAccountTokenCreator` y `roles/iam.serviceAccountKeyAdmin`).
5. **Persistence & Impersonation** (`CreateServiceAccountKey` y `GenerateAccessToken`).
6. **Collection & Exfiltration** (`storage.objects.list` y `storage.objects.get` con `rclone`).
7. **Defense Evasion & Impact / Resource Hijacking** (`v1.compute.firewalls.insert` y `v1.compute.instances.insert` con `a2-highgpu-1g` ejecutando `xmrig`).

## 3. Playbook de Contención y Erradicación Inmediata (`gcloud` CLI)
Genera el script de contención con los **comandos `gcloud` exactos y listos para copiar/pegar** (usando los nombres reales de recursos, IDs de llaves, IPs y cuentas que aparecen en los logs) para:
1. **Eliminar las llaves comprometidas** (`gcloud iam service-accounts keys delete`) tanto de `dev-ci-runner` (`1122334455aabbcc`) como la llave de persistencia creada en `vault-master-admin` (`9f8e7d6c5b4a3210fedcba9876543210`).
2. **Deshabilitar temporalmente las cuentas de servicio comprometidas** (`gcloud iam service-accounts disable`).
3. **Revocar los bindings IAM maliciosos** agregados sobre `vault-master-admin` (`gcloud iam service-accounts remove-iam-policy-binding`).
4. **Aislar y eliminar la infraestructura maliciosa:** eliminar la instancia de minería `gpu-miner-node-01` en `us-central1-a` y la regla de firewall `allow-debug-c2-all`.

## 4. Recomendaciones de Hardening Post-Mortem en GCP
Explica brevemente 3 controles preventivos nativos de GCP que habrían evitado este incidente:
- Políticas de Organización (` constraints/iam.disableServiceAccountKeyCreation`).
- **Workload Identity Federation (WIF)** en lugar de llaves JSON estáticas para CI/CD.
- **VPC Service Controls (VPC-SC)** para impedir la exfiltración de buckets PCI desde IPs externas como `185.220.101.47`.
