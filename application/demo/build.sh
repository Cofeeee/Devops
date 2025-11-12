#!/usr/bin/env bash
set -euo pipefail

TAG="latest"
while getopts "t:" opt; do
  case "$opt" in
    t) TAG="$OPTARG" ;;
    *) echo "Usage: $0 -t <tag>"; exit 1 ;;
  esac
done

echo "[build] tag=${TAG}"
# собираем jar (через Gradle Wrapper, который у тебя в проекте)
./gradlew clean bootJar
# билдим образ (multi-stage Dockerfile в корне проекта)
docker build -t spring-logs-demo:${TAG} .
echo "[build] done: spring-logs-demo:${TAG}"
