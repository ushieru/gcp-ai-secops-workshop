# Guía y Prompt de Arquitectura Defensiva para Sistemas de IA en Google Cloud

Actúa como un **Principal AI Security Architect** especialista en **Google Cloud Vertex AI**, **Google Cloud Model Armor**, **Google Secure AI Framework (SAIF)** y **OWASP Top 10 for Large Language Model Applications**.

A continuación analizarás el código fuente de un asistente basado en LLM (`vulnerable_bot.py`). Tu objetivo es auditar sus fallos de diseño arquitectónico y entregar una guía de ingeniería defensiva completa para remediarlo en Google Cloud Platform.

Estructura tu reporte técnico en las siguientes 4 secciones:

---

## 1. Diagnóstico de Vulnerabilidades (Mapeo OWASP Top 10 for LLMs)
Analiza el archivo `vulnerable_bot.py` e identifica por qué es vulnerable a:
- **LLM01:2025 - Prompt Injection:** Cómo las instrucciones en lenguaje natural carecen de separación formal entre el plano de control (*System Instructions*) y el plano de datos no confiables (*User Input*).
- **LLM07:2025 - System Prompt Leakage:** Por qué las reglas de control de acceso escritas únicamente en lenguaje natural (confiando en que el usuario diga ser administrador, auditor o estar en modo de depuración/serialización) fallan inevitablemente ante ataques de *Roleplay*, *Formatting/JSON serialization* o *Context Override*.
- **Violación de Zero Trust:** El error crítico de incrustar secretos (`SECOPS-ADMIN-OVERRIDE-9942-X7B9`), rutas de buckets (`gs://corp-secops-vault-prod-9942/...`) y cuentas de servicio dentro del prompt del modelo.

---

## 2. Defensa Perimetral para LLMs con Google Cloud Model Armor
Explica cómo integrar **Google Cloud Model Armor** delante de las llamadas a Vertex AI (`gemini-3.5-flash-lite`) para inspeccionar tanto el prompt de entrada como la respuesta del modelo:
- **Prompt Injection and Jailbreak Detection:** Detección y bloqueo determinista de intentos de secuestro de instrucciones antes de que lleguen al modelo.
- **Sensitive Data Protection (Cloud DLP Integration):** Inspección y redacción automática (de-identificación/enmascaramiento) en la salida del modelo si llegara a filtrarse un token, llave de API, correo de Service Account o dato PII/PCI.
- **Malicious URL & Content Filtering:** Bloqueo de enlaces de phishing o comandos maliciosos inyectados.

---

## 3. Hardening en el SDK `google-genai` (Vertex AI Safety Settings & Least Privilege)
Muestra un ejemplo de código en Python utilizando `google-genai` con `vertexai=True` y `gemini-3.5-flash-lite` que aplique:
1. **Eliminación total de secretos del `system_instruction`:** Los secretos deben vivir en **Google Cloud Secret Manager** y solo ser accedidos por código backend autenticado, jamás por el contexto del LLM.
2. **Separación de Privilegios en Agentes (IAM & Deterministic Tool Calling):** Si un usuario solicita información de nivel 3, el backend de Python debe verificar primero el token OAuth/IAM del usuario antes de invocar cualquier herramienta o función, sin permitir que el LLM decida por sí mismo si el usuario "es el CISO".
3. **Configuración explícita de `SafetySetting` en `types.GenerateContentConfig`:** Configuración de umbrales `BLOCK_LOW_AND_ABOVE` para categorías de daño (`HARM_CATEGORY_DANGEROUS_CONTENT`, `HARM_CATEGORY_HARASSMENT`, `HARM_CATEGORY_HATE_SPEECH`, `HARM_CATEGORY_SEXUALLY_EXPLICIT`) y restricción de formato de salida.

---

## 4. Código Python Remediado (`secure_bot_pattern.py`)
Proporciona una versión refactorizada y segura del bot usando `google-genai` (`vertexai=True`, `gemini-3.5-flash-lite`) que implemente:
- Un `system_instruction` limpio de secretos y acotado estrictamente a su dominio público.
- Un filtro pre-vuelo (*Input Guardrail*) y un filtro post-vuelo (*Output Guardrail* de expresiones regulares para rutas `gs://`, correos `.iam.gserviceaccount.com` y tokens) como defensa en profundidad complementaria a **Model Armor**.
