#!/usr/bin/env bash
# ==============================================================================
# Cloud & AI SecOps Workshop - Script de Limpieza y Cierre (cleanup.sh)
# Uso en Google Cloud Shell:
#   bash scripts/cleanup.sh
# ==============================================================================

set -uo pipefail

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${CYAN}======================================================================${NC}"
echo -e "${CYAN}  🧹 Cloud & AI SecOps Workshop - Limpieza y Protección de Créditos   ${NC}"
echo -e "${CYAN}======================================================================${NC}"

TARGET_PROJECT="${GOOGLE_CLOUD_PROJECT:-$(gcloud config get-value project 2>/dev/null || true)}"

if [[ -z "${TARGET_PROJECT}" || "${TARGET_PROJECT}" == "(unset)" ]]; then
    echo -e "${YELLOW}[!] No se detectó GOOGLE_CLOUD_PROJECT activo en la sesión.${NC}"
    read -r -p "👉 Ingresa el PROJECT_ID del taller que deseas limpiar (o presiona Enter para omitir pasos de GCP): " TARGET_PROJECT
fi

# 1. Deshabilitar la API de Vertex AI (con confirmación explícita para proteger proyectos compartidos)
if [[ -n "${TARGET_PROJECT}" && "${TARGET_PROJECT}" != "(unset)" ]]; then
    echo -e "${YELLOW}[!] Si '${TARGET_PROJECT}' es un proyecto compartido o personal que usas para otras tareas, responde 'N'.${NC}"
    read -r -p "❓ [1/3] ¿Deseas deshabilitar Vertex AI API (aiplatform.googleapis.com) en '${TARGET_PROJECT}'? [y/N]: " CONFIRM_DISABLE_API
    CONFIRM_DISABLE_API="${CONFIRM_DISABLE_API:-N}"
    if [[ "${CONFIRM_DISABLE_API}" =~ ^[Yy]$ ]]; then
        echo -e "${CYAN}[1/3] Deshabilitando Vertex AI API (aiplatform.googleapis.com) en '${TARGET_PROJECT}'...${NC}"
        if gcloud services disable aiplatform.googleapis.com --project="${TARGET_PROJECT}" --force; then
            echo -e "${GREEN}[✓] API aiplatform.googleapis.com deshabilitada correctamente.${NC}"
        else
            echo -e "${YELLOW}[!] No se pudo deshabilitar aiplatform.googleapis.com (es posible que ya esté deshabilitada o el proyecto no exista).${NC}"
        fi
    else
        echo -e "${YELLOW}[1/3] Conservaste aiplatform.googleapis.com habilitada en '${TARGET_PROJECT}'.${NC}"
    fi
else
    echo -e "${YELLOW}[1/3] Omitiendo deshabilitación de API (sin proyecto especificado).${NC}"
fi

# 2. Limpiar entorno virtual local y archivos temporales en Cloud Shell
echo -e "${CYAN}[2/3] Limpiando entorno virtual (.venv) y archivos temporales locales...${NC}"
rm -rf .venv venv __pycache__ scripts/__pycache__ lab-03-ai-red-teaming/__pycache__ ./*.tmp 2>/dev/null || true
echo -e "${GREEN}[✓] Entorno virtual y caché local eliminados.${NC}"

# 3. Ofrecer eliminación completa del proyecto temporal del taller
if [[ -n "${TARGET_PROJECT}" && "${TARGET_PROJECT}" != "(unset)" ]]; then
    echo ""
    echo -e "${YELLOW}⚠️  PASO RECOMENDADO PARA PROTEGER TUS CRÉDITOS EDUCATIVOS:${NC}"
    echo -e "Si creaste el proyecto '${YELLOW}${TARGET_PROJECT}${NC}' exclusivamente para este workshop,"
    echo -e "eliminarlo garantiza al 100% que no quedará ningún servicio ni consumo activo."
    read -r -p "❓ ¿Deseas eliminar por completo el proyecto '${TARGET_PROJECT}' ahora mismo? [y/N]: " CONFIRM_DELETE
    CONFIRM_DELETE="${CONFIRM_DELETE:-N}"

    if [[ "${CONFIRM_DELETE}" =~ ^[Yy]$ ]]; then
        echo -e "${CYAN}[3/3] Eliminando el proyecto '${TARGET_PROJECT}'...${NC}"
        if gcloud projects delete "${TARGET_PROJECT}" --quiet; then
            echo -e "${GREEN}[✓] Proyecto '${TARGET_PROJECT}' marcado para eliminación definitiva.${NC}"
            gcloud config unset project 2>/dev/null || true
        else
            echo -e "${RED}[!] Error al intentar eliminar el proyecto '${TARGET_PROJECT}'. Puedes eliminarlo manualmente desde https://console.cloud.google.com/cloud-resource-manager${NC}"
        fi
    else
        echo -e "${YELLOW}[3/3] Conservaste el proyecto '${TARGET_PROJECT}'. La API de Vertex AI ya fue deshabilitada.${NC}"
    fi
fi

echo ""
echo -e "${GREEN}======================================================================${NC}"
echo -e "${GREEN}✅ LIMPIEZA FINALIZADA CON ÉXITO${NC}"
echo -e "${GREEN}   • Recordatorio final: Verifica en Google Cloud Console -> Billing  ${NC}"
echo -e "${GREEN}     (https://console.cloud.google.com/billing) que no tengas otros   ${NC}"
echo -e "${GREEN}     proyectos de prueba con recursos activos consumiendo tus créditos.${NC}"
echo -e "${GREEN}======================================================================${NC}"
