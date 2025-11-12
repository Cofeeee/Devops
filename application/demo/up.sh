#!/usr/bin/env bash
set -euo pipefail

TAG="latest"
while getopts "t:" opt; do
  case "$opt" in
    t) TAG="$OPTARG" ;;
    *) echo "Usage: $0 -t <tag>"; exit 1 ;;
  esac
done

export IMAGE_TAG="${TAG}"
echo "[up] IMAGE_TAG=${IMAGE_TAG}"
docker compose up -d
docker compose ps
echo "[up] App:     http://localhost:8080/api/ping?name=world"
echo "[up] Grafana: http://localhost:3000 (admin/admin)"
