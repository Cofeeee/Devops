#!/usr/bin/env bash
set -euo pipefail

echo "[down] stopping..."
docker compose down -v
