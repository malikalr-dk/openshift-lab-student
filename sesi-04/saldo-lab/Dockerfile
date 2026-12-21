FROM docker.io/library/maven:3.9-eclipse-temurin-17 AS builder
WORKDIR /build
COPY pom.xml .
COPY src ./src
RUN mvn -B package

FROM docker.io/library/eclipse-temurin:17-jre
COPY --from=builder /build/target/saldo.jar /app.jar
RUN chmod 644 /app.jar
USER 1001
EXPOSE 8080
ENTRYPOINT ["java","-jar","/app.jar"]
