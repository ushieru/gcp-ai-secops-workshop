#!/usr/bin/env python3
"""
Cloud & AI SecOps Workshop - Motor de Análisis de Seguridad con Vertex AI
=========================================================================
Este script utiliza exclusivamente el SDK oficial `google-genai` conectado a
Vertex AI (`vertexai=True`) mediante Application Default Credentials (ADC)
de Google Cloud Shell y el modelo `gemini-3.5-flash-lite` (endpoint `global`).

Ejemplos de uso:
  python3 scripts/analyze_with_gemini.py \
      --file lab-01-iac-audit/main.tf \
      --prompt lab-01-iac-audit/prompt_auditoria.md \
      --mode audit

  python3 scripts/analyze_with_gemini.py \
      --file lab-02-incident-response/cloud_audit_logs.json \
      --prompt lab-02-incident-response/prompt_triaje.md \
      --mode forensics
"""

import argparse
import os
import subprocess
import sys
from pathlib import Path

try:
    from google import genai
    from google.genai import types
except ImportError:
    print(
        "\033[0;31m[ERROR] El paquete 'google-genai' no está instalado.\n"
        "Ejecuta primero: source scripts/setup.sh\033[0m",
        file=sys.stderr,
    )
    sys.exit(1)

MODEL_ID = os.environ.get("VERTEX_MODEL_ID", "gemini-3.5-flash-lite")

MODE_SYSTEM_INSTRUCTIONS = {
    "audit": (
        "Eres un Principal Cloud Security Architect especialista en Google Cloud Platform (GCP), "
        "Terraform (IaC) e IAM Security. Realizas auditorías técnicas exhaustivas, "
        "clasificas hallazgos por severidad (CRÍTICA, ALTA, MEDIA, BAJA), explicas el vector de "
        "explotación real y entregas código remediado bajo el principio de Least Privilege."
    ),
    "forensics": (
        "Eres un Senior Cloud Incident Responder (DFIR / Blue Team Lead) especialista en "
        "Google Cloud Audit Logs y MITRE ATT&CK for Cloud. Analizas evidencia forense JSON con "
        "precisión quirúrgica, reconstruyes líneas de tiempo en UTC, identificas actores e IPs "
        "involucradas y generas comandos gcloud exactos de contención y erradicación."
    ),
    "custom": (
        "Eres un Senior Cloud & AI Security Architect especialista en Google Cloud Platform, "
        "Vertex AI, Model Armor y OWASP Top 10 for LLM Applications. Responde en español técnico "
        "claro, estructurado y accionable."
    ),
}

DEFAULT_PROMPTS_BY_MODE = {
    "audit": "lab-01-iac-audit/prompt_auditoria.md",
    "forensics": "lab-02-incident-response/prompt_triaje.md",
    "custom": "lab-03-ai-red-teaming/prompt_defensa.md",
}


def resolve_gcp_project() -> str:
    """Obtiene el Project ID desde GOOGLE_CLOUD_PROJECT o desde gcloud config."""
    project = os.environ.get("GOOGLE_CLOUD_PROJECT", "").strip()
    if project and project != "(unset)":
        return project

    try:
        result = subprocess.run(
            ["gcloud", "config", "get-value", "project"],
            capture_output=True,
            text=True,
            check=False,
        )
        candidate = result.stdout.strip()
        if candidate and candidate != "(unset)":
            os.environ["GOOGLE_CLOUD_PROJECT"] = candidate
            return candidate
    except FileNotFoundError:
        pass

    print(
        "\033[0;31m[ERROR] No se encontró la variable GOOGLE_CLOUD_PROJECT.\n"
        "Ejecuta 'source scripts/setup.sh' o exporta GOOGLE_CLOUD_PROJECT=<tu-project-id>.\033[0m",
        file=sys.stderr,
    )
    sys.exit(1)


def read_text_file(file_path: str, label: str) -> str:
    """Lee un archivo de texto validando su existencia."""
    path = Path(file_path)
    if not path.is_file():
        print(
            f"\033[0;31m[ERROR] No se encontró el archivo de {label}: {file_path}\033[0m",
            file=sys.stderr,
        )
        sys.exit(1)
    return path.read_text(encoding="utf-8")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description=f"Analizador Cloud & AI SecOps impulsado por Vertex AI ({MODEL_ID})"
    )
    parser.add_argument(
        "--file",
        "-f",
        required=True,
        help="Ruta del artefacto técnico a auditar o analizar (ej. main.tf, cloud_audit_logs.json)",
    )
    parser.add_argument(
        "--prompt",
        "-p",
        required=False,
        help="Ruta del archivo Markdown con el prompt de instrucciones (ej. prompt_auditoria.md)",
    )
    parser.add_argument(
        "--mode",
        "-m",
        choices=["audit", "forensics", "custom"],
        default="audit",
        help="Modo de operación SecOps: audit (Lab 01), forensics (Lab 02) o custom (Lab 03)",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()

    # Resolver proyecto y endpoint garantizando conexión a Vertex AI
    project_id = resolve_gcp_project()
    location = os.environ.get("GOOGLE_CLOUD_LOCATION", "global").strip() or "global"

    prompt_path = args.prompt or DEFAULT_PROMPTS_BY_MODE.get(args.mode)
    if not prompt_path:
        print(
            "\033[0;31m[ERROR] Debes especificar --prompt <ruta_prompt_md>.\033[0m",
            file=sys.stderr,
        )
        sys.exit(1)

    artifact_content = read_text_file(args.file, "artefacto (--file)")
    prompt_content = read_text_file(prompt_path, "prompt (--prompt)")

    print("\033[0;36m" + "=" * 78)
    print(" 🛡️  CLOUD & AI SECOPS ANALYZER - GOOGLE CLOUD VERTEX AI")
    print("=" * 78 + "\033[0m")
    print(f" • Proyecto GCP  : \033[0;32m{project_id}\033[0m")
    print(f" • Endpoint IA   : \033[0;32m{location}\033[0m")
    print(f" • Modelo IA     : \033[0;32m{MODEL_ID} (vertexai=True)\033[0m")
    print(f" • Modo SecOps   : \033[1;33m{args.mode.upper()}\033[0m")
    print(f" • Artefacto     : {args.file}")
    print(f" • Prompt Guía   : {prompt_path}")
    print("\033[0;36m" + "-" * 78 + "\033[0m")
    print("⏳ Enviando artefacto a Vertex AI para análisis profundo...\n")

    # Inicialización obligatoria del cliente usando Vertex AI y credenciales ADC
    client = genai.Client(
        vertexai=True,
        project=project_id,
        location=location,
    )

    combined_user_input = (
        f"{prompt_content}\n\n"
        f"--- INICIO DEL ARTEFACTO A ANALIZAR ({args.file}) ---\n"
        f"{artifact_content}\n"
        f"--- FIN DEL ARTEFACTO A ANALIZAR ({args.file}) ---\n"
    )

    config = types.GenerateContentConfig(
        system_instruction=MODE_SYSTEM_INSTRUCTIONS[args.mode],
        temperature=0.2,
    )

    try:
        response = client.models.generate_content(
            model=MODEL_ID,
            contents=combined_user_input,
            config=config,
        )
    except Exception as exc:
        print(
            f"\033[0;31m[ERROR DE VERTEX AI] Falló la invocación a {MODEL_ID} en Vertex AI ({location}):\n"
            f"{exc}\n\n"
            "Sugerencias de diagnóstico:\n"
            "  1. Verifica que ejecutaste: source scripts/setup.sh\n"
            "  2. Confirma que GOOGLE_CLOUD_LOCATION=\"global\" para modelos Gemini 3.x.\n"
            "  3. Confirma que la API aiplatform.googleapis.com está habilitada en tu proyecto.\n"
            "  4. Si Cloud Shell solicita autorización, haz clic en 'Authorize'.\033[0m",
            file=sys.stderr,
        )
        sys.exit(1)

    print("\033[0;32m" + "=" * 78)
    print(f" 📋 REPORTE DE SEGURIDAD GENERADO POR {MODEL_ID.upper()} (VERTEX AI)")
    print("=" * 78 + "\033[0m\n")
    print(response.text)
    print("\n\033[0;36m" + "=" * 78)
    print(" ✅ Análisis finalizado sin desplegar recursos persistentes.")
    print("=" * 78 + "\033[0m")


if __name__ == "__main__":
    main()
