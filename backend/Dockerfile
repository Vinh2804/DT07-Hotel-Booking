# Build tu thu muc goc cua repo:  docker build -f backend/Dockerfile -t hotelcore .
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /repo
COPY backend/pom.xml backend/pom.xml
COPY frontend frontend
COPY database database
COPY backend/src backend/src
RUN mvn -q -f backend/pom.xml -DskipTests package

FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /repo/backend/target/*.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
