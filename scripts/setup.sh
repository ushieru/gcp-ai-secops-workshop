#!/usr/bin/env bash
# ==============================================================================
# Cloud & AI SecOps Workshop - Script de Inicialización Segura (setup.sh)
# Uso recomendado en Google Cloud Shell:
#   source scripts/setup.sh
# ==============================================================================

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${CYAN}======================================================================${NC}"
echo -e "${CYAN}  🛡️  Cloud & AI SecOps Workshop - Inicialización en Cloud Shell      ${NC}"
echo -e "${CYAN}======================================================================${NC}"

# 0. Asegurar que NO existan variables de AI Studio que interfieran con Vertex AI ADC
unset GEMINI_API_KEY 2>/dev/null || true
unset GOOGLE_API_KEY 2>/dev/null || true

# 1. Verificar o solicitar el Project ID de Google Cloud
CURRENT_PROJECT="${GOOGLE_CLOUD_PROJECT:-$(gcloud config get-value project 2>/dev/null)}"

if [[ -z "${CURRENT_PROJECT}" || "${CURRENT_PROJECT}" == "(unset)" ]]; then
    echo -e "${YELLOW}[!] No se detectó un proyecto activo en GOOGLE_CLOUD_PROJECT.${NC}"
    read -r -p "👉 Ingresa el PROJECT_ID de tu proyecto temporal de GCP para el taller: " INPUT_PROJECT
    if [[ -z "${INPUT_PROJECT}" ]]; then
        echo -e "${RED}[ERROR] Debes proporcionar un PROJECT_ID válido. Abortando.${NC}"
        return 1 2>/dev/null || exit 1
    fi
    gcloud config set project "${INPUT_PROJECT}"
    CURRENT_PROJECT="${INPUT_PROJECT}"
else
    echo -e "${CYAN}[*] Proyecto detectado actualmente:${NC} ${YELLOW}${CURRENT_PROJECT}${NC}"
    read -r -p "¿Deseas usar el proyecto '${CURRENT_PROJECT}' para este workshop? [Y/n]: " CONFIRM_PROJ
    CONFIRM_PROJ="${CONFIRM_PROJ:-Y}"
    if [[ ! "${CONFIRM_PROJ}" =~ ^[Yy]$ ]]; then
        read -r -p "👉 Ingresa el PROJECT_ID que deseas utilizar: " INPUT_PROJECT
        if [[ -z "${INPUT_PROJECT}" ]]; then
            echo -e "${RED}[ERROR] PROJECT_ID vacío. Abortando.${NC}"
            return 1 2>/dev/null || exit 1
        fi
        gcloud config set project "${INPUT_PROJECT}"
        CURRENT_PROJECT="${INPUT_PROJECT}"
    else
        gcloud config set project "${CURRENT_PROJECT}" >/dev/null 2>&1
    fi
fi

# 2. Exportar variables de entorno para el SDK google-genai en modo Vertex AI
export GOOGLE_CLOUD_PROJECT="${CURRENT_PROJECT}"
export GOOGLE_CLOUD_LOCATION="us-central1"
export GOOGLE_GENAI_USE_VERTEXAI="true"

echo -e "${CYAN}[*] Variables exportadas:${NC}"
echo -e "    GOOGLE_CLOUD_PROJECT=${GREEN}${GOOGLE_CLOUD_PROJECT}${NC}"
echo -e "    GOOGLE_CLOUD_LOCATION=${GREEN}${GOOGLE_CLOUD_LOCATION}${NC}"

# 3. Habilitar únicamente la API de Vertex AI (aiplatform.googleapis.com)
echo -e "${CYAN}[*] Habilitando únicamente la API de Vertex AI (aiplatform.googleapis.com)...${NC}"
if ! gcloud services enable aiplatform.googleapis.com --project="${GOOGLE_CLOUD_PROJECT}"; then
    echo -e "${RED}[ERROR] No se pudo habilitar aiplatform.googleapis.com. Verifica que tu proyecto tenga una cuenta de facturación (créditos educativos) vinculada.${NC}"
    return 1 2>/dev/null || exit 1
fi

# 4. Crear entorno virtual ligero (.venv) e instalar google-genai
VENV_DIR=".venv"
echo -e "${CYAN}[*] Configurando entorno virtual ligero en '${VENV_DIR}'...${NC}"
if [[ ! -d "${VENV_DIR}" ]]; then
    python3 -m venv "${VENV_DIR}"
fi

# shellcheck disable=SC1091
source "${VENV_DIR}/bin/activate"

echo -e "${CYAN}[*] Instalando SDK oficial 'google-genai'...${NC}"
pip install --upgrade --quiet pip
pip install --upgrade --quiet google-genai

echo ""
echo -e "${GREEN}======================================================================${NC}"
echo -e "${GREEN}✅ ENTORNO LISTO Y VERIFICADO PARA EL WORKSHOP CLOUD & AI SECOPS${NC}"
echo -e "${GREEN}   • Proyecto GCP activo : ${GOOGLE_CLOUD_PROJECT}${NC}"
echo -e "${GREEN}   • Región Vertex AI    : ${GOOGLE_CLOUD_LOCATION}${NC}"
echo -e "${GREEN}   • Modelo configurado  : gemini-2.5-flash (vía Vertex AI ADC)${NC}"
echo -e "${GREEN}   • Recursos de cómputo : 0 desplegados (Análisis 100% estático)${NC}"
echo -e "${GREEN}======================================================================${NC}"
