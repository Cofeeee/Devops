param(
  [string]$t = "latest"
)

$ErrorActionPreference = "Stop"

Write-Host "[build] tag=$t"

# Сборка jar через Gradle Wrapper (файл gradlew должен быть в корне проекта)
# Если wrapper не добавлен, сначала выполни: ./gradlew wrapper
./gradlew clean bootJar

# Docker multi-stage build (Dockerfile в корне проекта)
docker build -t spring-logs-demo:$t .

Write-Host "[build] done: spring-logs-demo:$t"
