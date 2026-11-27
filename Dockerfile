FROM eclipse-temurin:21-jdk AS build
WORKDIR /workspace
COPY gradlew settings.gradle.kts build.gradle.kts ./
COPY gradle gradle
RUN chmod +x gradlew

# Warm buildscript & main dependencies with lower concurrency and backoff retries
RUN set -e; \
    for attempt in 1 2 3 4; do \
      ./gradlew testClasses --no-daemon --max-workers=2 -q && break; \
      if [ "$attempt" -eq 4 ]; then exit 1; fi; \
      echo "Gradle warmup failed (attempt $attempt/4), backing off..."; \
      sleep $((attempt * 8)); \
    done

COPY src src
RUN ./gradlew bootJar --no-daemon --max-workers=2 -q

FROM eclipse-temurin:21-jre
WORKDIR /app
RUN useradd --system --no-create-home platito
COPY --from=build /workspace/build/libs/platito-backend-*.jar app.jar
USER platito
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
