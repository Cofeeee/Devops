# ---------- build stage ----------
FROM gradle:8.10.2-jdk21 AS build
WORKDIR /workspace
COPY settings.gradle.kts build.gradle.kts ./
COPY src ./src
# если есть gradle/libs.versions.toml и т.п. — тоже скопируй
# COPY gradle ./gradle
# COPY gradlew gradlew.bat ./
RUN gradle --no-daemon clean bootJar

# ---------- runtime stage ----------
FROM eclipse-temurin:21-jre
WORKDIR /opt/app
# Берём любой собранный bootJar из build/libs и называем его app.jar
COPY --from=build /workspace/build/libs/*-SNAPSHOT.jar app.jar
# Если у тебя в build.gradle.kts задано archiveFileName = "app.jar",
# то можно и так:
# COPY --from=build /workspace/build/libs/app.jar app.jar

EXPOSE 8080
ENTRYPOINT ["java","-jar","app.jar"]
