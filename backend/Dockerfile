# One file for every service; docker-compose.yml passes its name in SERVICE.
# The tests need Docker, so they run with ./mvnw verify and not here.
ARG JAVA_VERSION=21.0.13.1_2

FROM eclipse-temurin:${JAVA_VERSION}-jdk-alpine-3.24 AS build
ARG SERVICE
WORKDIR /build
COPY ${SERVICE}/ ./
# The downloaded libraries are shared between the services, one build at a time.
RUN --mount=type=cache,target=/root/.m2,sharing=locked \
	./mvnw -B -ntp package -DskipTests && mv target/*-SNAPSHOT.jar app.jar

FROM eclipse-temurin:${JAVA_VERSION}-jre-alpine-3.24
# /data/covers: the volume of book-service takes its owner from this folder.
RUN adduser -S -D -H bookgo && install -d -o bookgo /data/covers
USER bookgo
WORKDIR /app
COPY --from=build /build/app.jar ./
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=60", "-jar", "app.jar"]
