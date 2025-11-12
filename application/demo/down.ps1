$ErrorActionPreference = "Stop"
Write-Host "[down] stopping and removing volumes..."
docker compose down -v
