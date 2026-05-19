#!/bin/bash
# =============================================
# Saikatbro GCP Auto Deploy Tool
# Path: /saikat | UID: saikatbro
# =============================================

set -e

GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

clear
echo -e "\( {CYAN}======================================== \){NC}"
echo -e "\( {GREEN}     Saikatbro GCP Auto Deploy Tool \){NC}"
echo -e "\( {CYAN}======================================== \){NC}"
echo ""

# গুগল ক্লাউড প্রজেক্ট সিলেক্ট
echo -e "\( {YELLOW}গুগল ক্লাউড প্রজেক্ট আইডি দাও: \){NC}"
read -r PROJECT_ID

SERVICE_NAME="saikatbro"
REGION="us-central1"
PORT=8080
PATH_NAME="/saikat"

echo -e "${GREEN}✅ প্রজেক্ট: $PROJECT_ID | সার্ভিস: \( SERVICE_NAME \){NC}"

# API Enable
gcloud services enable cloudbuild.googleapis.com run.googleapis.com artifactregistry.googleapis.com --project=$PROJECT_ID

# UUID জেনারেট
UUID=$(cat /proc/sys/kernel/random/uuid)

echo -e "\( {GREEN}✅ নতুন UUID তৈরি হয়েছে \){NC}"

# Dockerfile তৈরি
cat > Dockerfile << EOF
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
    curl unzip ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Xray ডাউনলোড
RUN curl -L -o xray.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip \
    && unzip xray.zip && chmod +x xray && mv xray /usr/local/bin/ \
    && rm xray.zip config.json LICENSE README.md

COPY config.json /config.json

CMD ["/usr/local/bin/xray", "run", "-c", "/config.json"]
EOF

# config.json তৈরি (VLESS + WS)
cat > config.json << EOF
{
  "log": {
    "loglevel": "warning"
  },
  "inbounds": [{
    "port": 8080,
    "protocol": "vless",
    "tag": "vless-ws",
    "settings": {
      "clients": [{
        "id": "$UUID",
        "level": 0
      }],
      "decryption": "none"
    },
    "streamSettings": {
      "network": "ws",
      "wsSettings": {
        "path": "$PATH_NAME"
      }
    }
  }],
  "outbounds": [{
    "protocol": "freedom"
  }]
}
EOF

echo -e "\( {GREEN}✅ Dockerfile এবং config.json তৈরি হয়েছে \){NC}"

# Build & Deploy
echo -e "\( {YELLOW}বিল্ড ও ডিপ্লয় চলছে... \){NC}"

gcloud builds submit --tag gcr.io/$PROJECT_ID/$SERVICE_NAME . --project=$PROJECT_ID

gcloud run deploy $SERVICE_NAME \
  --image gcr.io/$PROJECT_ID/$SERVICE_NAME \
  --platform managed \
  --region $REGION \
  --allow-unauthenticated \
  --port $PORT \
  --cpu 1 --memory 512Mi \
  --project=$PROJECT_ID

echo -e "\( {GREEN}🎉 ডিপ্লয় সম্পন্ন! \){NC}"

# লিংক জেনারেট
SERVICE_URL=$(gcloud run services describe $SERVICE_NAME --region=$REGION --project=$PROJECT_ID --format="value(status.url)")

echo -e "\( {CYAN}======================================== \){NC}"
echo -e "\( {GREEN}✅ তোমার Saikatbro VLESS লিংক: \){NC}"
echo ""
echo -e "vless://$UUID@\( SERVICE_URL:443?type=ws&path=%2Fsaikat&security=tls&host= \)(echo $SERVICE_URL | sed 's|https://||')#Saikatbro-GCP"
echo ""
echo -e "\( {YELLOW}এই লিংক কপি করে নাও \){NC}"
echo -e "\( {CYAN}======================================== \){NC}"
