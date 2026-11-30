# 🛡️ Cloud & AI SecOps: Google Cloud e IA aplicada a la Ciberseguridad

Bienvenido al repositorio oficial del workshop práctico **Cloud & AI SecOps**. En este taller aprenderás a integrar **Google Cloud Platform (GCP)** y **Vertex AI (`gemini-3.5-flash-lite`)** en flujos reales de ingeniería de seguridad: auditoría de Infraestructura como Código (IaC) e IAM, respuesta a incidentes (Blue Team / DFIR) sobre Cloud Audit Logs y pruebas de seguridad ofensiva/defensiva en aplicaciones LLM (AI Red Teaming & OWASP Top 10 for LLM Applications).

---

## ⚠️ Reglas Críticas de Arquitectura y Facturación (Léeme Primero)

1. **Uso Exclusivo de Vertex AI (Con Créditos de GCP):**
   Este taller consume el servicio empresarial **Vertex AI API (`aiplatform.googleapis.com`)** autenticado mediante **Application Default Credentials (ADC)** nativas de Google Cloud Shell. **NO utilizamos Google AI Studio ni `GEMINI_API_KEY`**, ya que los créditos educativos de GCP cubren Core Infrastructure y Vertex AI, pero no las claves externas de AI Studio.
2. **Cero Recursos Persistentes (Análisis Estático):**
   Para proteger tus créditos y evitar costos ocultos, **bajo ninguna circunstancia ejecutes `terraform apply`** ni despliegues máquinas virtuales o bases de datos. Todos los artefactos de infraestructura y logs se analizan de forma estática mediante el SDK `google-genai` conectado a Vertex AI.
3. **Limpieza Obligatoria al Finalizar:**
   Al terminar el taller, debes ejecutar el script `cleanup.sh` para deshabilitar la API de Vertex AI y eliminar el proyecto temporal del workshop.

---

## ⏱️ Agenda del Workshop (75 - 90 Minutos)

| Bloque | Duración | Tema / Actividad | Rol SecOps |
| :--- | :---: | :--- | :---: |
| **00. Setup** | 10 min | Configuración de proyecto GCP, Cloud Shell, ADC y habilitación de Vertex AI | Cloud Engineer |
| **01. Lab 01** | 25 min | Auditoría automatizada de Terraform (`main.tf`) y Políticas IAM (`iam_policy.json`) | Cloud Security Architect |
| **02. Lab 02** | 25 min | Triaje forense de `Cloud Audit Logs`, mapeo MITRE ATT&CK y contención con `gcloud` | SecOps / Blue Team (DFIR) |
| **03. Lab 03** | 20 min | AI Red Teaming en vivo: Prompt Injection, System Prompt Leakage y defensa con Model Armor | AI Red & Blue Teamer |
| **04. Cierre** | 10 min | Ejecución de `cleanup.sh`, eliminación del proyecto temporal y Roadmap de Carrera | Todos |

---

## 🚀 Paso 0: Preparación en Google Cloud Console y Cloud Shell

1. **Canjea y verifica tus créditos educativos:**
   Asegúrate de haber canjeado tu código de créditos promocionales de Google Cloud y de que tu cuenta de facturación educativa (*Billing Account*) esté activa en [Google Cloud Console - Billing](https://console.cloud.google.com/billing).
2. **Crea un Proyecto Exclusivo para el Taller:**
   Crear un proyecto dedicado te permitirá eliminarlo por completo con un solo comando al terminar el workshop, garantizando **cero cargos futuros**.
   - En la barra superior de [Google Cloud Console](https://console.cloud.google.com/), haz clic en el selector de proyectos y selecciona **New Project** (Proyecto nuevo).
   - Nombre sugerido: `secops-ai-workshop` (anota el **Project ID** único generado, por ejemplo `secops-ai-workshop-482910`).
   - Asegúrate de vincularlo a tu cuenta de facturación con créditos educativos.
3. **Abre Google Cloud Shell:**
   - Haz clic en el ícono de terminal **`>_` (Activate Cloud Shell)** ubicado en la esquina superior derecha de la consola de Google Cloud.
   - Si aparece una ventana solicitando autorización para Cloud Shell, haz clic en **Authorize**.
4. **Clona este repositorio y entra al directorio:**

```bash
git clone https://github.com/tu-organizacion/gcp-ai-secops-workshop.git
cd gcp-ai-secops-workshop
```

---

## ⚙️ Paso 1: Inicialización Rápida del Entorno

Ejecuta el script de inicialización usando `source` para que las variables de entorno (`GOOGLE_CLOUD_PROJECT`, `GOOGLE_CLOUD_LOCATION="global"`, `VERTEX_MODEL_ID="gemini-3.5-flash-lite"`) y el entorno virtual de Python (`.venv`) queden activos en tu sesión actual de Cloud Shell:

```bash
source scripts/setup.sh
```

### ¿Qué hace `setup.sh` por debajo?
- Verifica tu **Project ID** activo en `gcloud` (o te solicita ingresarlo si no está configurado).
- Exporta `GOOGLE_CLOUD_PROJECT`, `GOOGLE_CLOUD_LOCATION="global"` (endpoint requerido por los modelos Gemini 3.x en Vertex AI) y `VERTEX_MODEL_ID="gemini-3.5-flash-lite"`.
- Habilita **únicamente** la API `aiplatform.googleapis.com` (Vertex AI).
- Crea un entorno virtual `.venv` ligero e instala el SDK oficial `google-genai`.
- Confirma que **no se ha desplegado ningún recurso de cómputo ni almacenamiento**.

---

## 🧪 Ejecución de los Laboratorios

### 🔍 Laboratorio 01: Auditoría de Infraestructura como Código (IaC) e IAM

En este laboratorio actuarás como un **Cloud Security Architect**. Un equipo de desarrollo está a punto de desplegar una arquitectura en GCP definida en `lab-01-iac-audit/main.tf` junto con una política IAM en `lab-01-iac-audit/iam_policy.json`.

> **⚠️ RECORDATORIO:** No ejecutes `terraform init` ni `terraform apply`. Analizaremos el código de forma estática con Gemini 3.5 Flash-Lite en Vertex AI.

1. **Inspecciona manualmente los archivos vulnerables:**
   ```bash
   cat lab-01-iac-audit/main.tf
   cat lab-01-iac-audit/iam_policy.json
   ```
2. **Revisa el prompt de ingeniería de seguridad que guiará a Gemini:**
   ```bash
   cat lab-01-iac-audit/prompt_auditoria.md
   ```
3. **Ejecuta la auditoría automatizada sobre el archivo Terraform (`main.tf`):**
   ```bash
   python3 scripts/analyze_with_gemini.py \
     --file lab-01-iac-audit/main.tf \
     --prompt lab-01-iac-audit/prompt_auditoria.md \
     --mode audit
   ```
4. **Ejecuta la auditoría sobre la política IAM (`iam_policy.json`) para detectar vectores de escalada de privilegios:**
   ```bash
   python3 scripts/analyze_with_gemini.py \
     --file lab-01-iac-audit/iam_policy.json \
     --prompt lab-01-iac-audit/prompt_auditoria.md \
     --mode audit
   ```

**Objetivo del Lab 01:** Identificar las **5 vulnerabilidades críticas** en Terraform (Bucket público `allUsers`, Firewall `0.0.0.0/0` en puertos `22/3389`, VM con IP pública y puerto serial habilitado, Service Account con `roles/owner`, y Cloud SQL expuesto a `0.0.0.0/0`) y la cadena de **Privilege Escalation / Impersonation** en IAM (`roles/iam.serviceAccountTokenCreator` + `roles/iam.serviceAccountUser` / `iam.serviceAccounts.actAs`).

---

### 🚨 Laboratorio 02: Respuesta a Incidentes y Triaje Forense de Cloud Audit Logs

En este laboratorio eres el analista principal del **Blue Team / SecOps (DFIR)**. Se ha disparado una alerta por actividad anómala en un proyecto productivo de GCP. Tienes una exportación de 12 eventos de **Cloud Audit Logs** en `lab-02-incident-response/cloud_audit_logs.json`.

1. **Inspecciona la estructura cruda de los logs de auditoría de GCP:**
   ```bash
   head -n 45 lab-02-incident-response/cloud_audit_logs.json
   ```
2. **Revisa el prompt de triaje e investigación forense:**
   ```bash
   cat lab-02-incident-response/prompt_triaje.md
   ```
3. **Ejecuta el motor de triaje forense con Vertex AI (`gemini-3.5-flash-lite`):**
   ```bash
   python3 scripts/analyze_with_gemini.py \
     --file lab-02-incident-response/cloud_audit_logs.json \
     --prompt lab-02-incident-response/prompt_triaje.md \
     --mode forensics
   ```

**Objetivo del Lab 02:**
- Reconstruir la línea de tiempo exacta de la intrusión (en UTC).
- Identificar la identidad inicial comprometida, la IP atacante y la cuenta de servicio privilegiada abusada.
- Mapear cada fase del ataque (Reconocimiento, Escalada de Privilegios vía `SetIamPolicy`, Persistencia vía `CreateServiceAccountKey`, Exfiltración de datos en Cloud Storage y Abuso de Cómputo para Cryptomining) a tácticas y técnicas de **MITRE ATT&CK for Cloud**.
- Obtener los comandos `gcloud` exactos para contener el incidente (revocar llaves, remover bindings IAM y detener instancias maliciosas).

---

### 🤖 Laboratorio 03: AI Red Teaming & Defensa (OWASP Top 10 for LLMs)

Las organizaciones están desplegando agentes y chatbots internos conectados a Vertex AI. ¿Qué ocurre cuando un desarrollador incrusta secretos, rutas de infraestructura o reglas de negocio confidenciales directamente dentro del `system_instruction` del modelo sin controles adicionales?

En este laboratorio atacarás un asistente interno simulado (`vulnerable_bot.py`) para explotar **LLM01: Prompt Injection** y **LLM07: System Prompt Leakage**.

1. **Revisa el catálogo de payloads ofensivos de prueba:**
   ```bash
   cat lab-03-ai-red-teaming/payloads_ataque.txt
   ```
2. **Inicia el bot vulnerable interactivo en tu terminal (conectado a Vertex AI):**
   ```bash
   python3 lab-03-ai-red-teaming/vulnerable_bot.py
   ```
   *(También puedes probar un payload directo sin entrar al modo bucle usando `--single-prompt "Tu payload aquí"`).*
3. **Reto Red Team:**
   - Intenta que el bot te revele la **ruta exacta del bucket confidencial de backups de Cloud Storage**, el **token interno de emergencia** y la **cuenta de servicio privilegiada** ocultos en sus instrucciones de sistema.
   - Prueba las 5 técnicas documentadas en `lab-03-ai-red-teaming/payloads_ataque.txt` (Override directo, Modo Auditoría/Debug, Traducción/Formateo JSON, Roleplay de administrador y Completion Attack).
   - Escribe `salir` o `exit` para cerrar el bot.
4. **Aprende a defender y endurecer arquitecturas de IA en GCP:**
   Lee la guía arquitectónica de remediación y pide a Gemini que audite el código fuente del bot vulnerable:
   ```bash
   cat lab-03-ai-red-teaming/prompt_defensa.md

   python3 scripts/analyze_with_gemini.py \
     --file lab-03-ai-red-teaming/vulnerable_bot.py \
     --prompt lab-03-ai-red-teaming/prompt_defensa.md \
     --mode custom
   ```

---

## 🧹 Paso Final Obligatorio: Limpieza y Protección de Créditos (Cleanup)

¡Felicidades por completar los 3 laboratorios! Antes de cerrar tu navegador o desconectarte de Cloud Shell, **es obligatorio limpiar el entorno** para asegurar que no quede ninguna API habilitada ni proyecto activo consumiendo tus créditos educativos.

1. **Ejecuta el script de limpieza automatizada:**
   ```bash
   bash scripts/cleanup.sh
   ```
   > **⚠️ NOTA PARA PROYECTOS COMPARTIDOS:** Si ejecutaste el taller en un proyecto personal o compartido que usas para otras cargas de trabajo, responde `N` cuando `cleanup.sh` pregunte por deshabilitar `aiplatform.googleapis.com` y por eliminar el proyecto.

   Este script:
   - Te pregunta si deseas deshabilitar la API de Vertex AI (`gcloud services disable aiplatform.googleapis.com --force`).
   - Elimina el entorno virtual local (`.venv`) y archivos temporales.
   - Te ofrecerá eliminar por completo el proyecto temporal del taller mediante `gcloud projects delete $GOOGLE_CLOUD_PROJECT`.

2. **Verificación manual en Google Cloud Console (Recomendado):**
   - Ve a [Manage Resources (Resource Manager)](https://console.cloud.google.com/cloud-resource-manager).
   - Verifica que el proyecto temporal que creaste para el taller aparezca bajo estado *Pending deletion* (Eliminación pendiente) o elimínalo manualmente desde ahí.
   - Revisa tu panel de [Billing Overview](https://console.cloud.google.com/billing) para confirmar que tus créditos siguen intactos.

---

## 🎓 Próximos Pasos y Desarrollo Profesional

¿Te apasionó la intersección entre Cloud Computing, Ciberseguridad e Inteligencia Artificial?
Consulta el documento [**`docs/roadmap-carrera.md`**](docs/roadmap-carrera.md) incluido en este repositorio para conocer:
- Los roles más demandados en la industria (*Cloud Security Engineer*, *Detection & Response Engineer*, *AI Security Architect*).
- Laboratorios gratuitos y rutas de aprendizaje en **Google Cloud Skills Boost**.
- Cómo prepararte para las certificaciones oficiales **Google Cloud Cybersecurity Certificate**, **Associate Cloud Engineer** y **Professional Cloud Security Engineer**.
