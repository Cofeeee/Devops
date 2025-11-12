param(
  [string]$t = "latest"
)

$ErrorActionPreference = "Stop"

$env:IMAGE_TAG = $t
Write-Host "[up] IMAGE_TAG=$($env:IMAGE_TAG)"

docker compose up -d
docker compose ps

Write-Host "[up] App:     http://localhost:8080/api/ping?name=world"
Write-Host "[up] Grafana: http://localhost:3000 (admin / admin)"
