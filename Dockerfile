# Stage 1: Build file WAR bằng Maven và tải PostgreSQL JDBC driver
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app

# Dùng Google Maven Central mirror để tránh lỗi 429 Too Many Requests trên Render
RUN mkdir -p /root/.m2 && printf '<settings><mirrors><mirror><id>google-maven-central</id><name>GCS Maven Central mirror</name><url>https://maven-central.storage-download.googleapis.com/maven2</url><mirrorOf>central</mirrorOf></mirror></mirrors></settings>' > /root/.m2/settings.xml

COPY pom.xml .
COPY src ./src
RUN mvn package -DskipTests \
    && mvn dependency:copy -Dartifact=org.postgresql:postgresql:42.7.4 -DoutputDirectory=/app/lib

# Stage 2: Chạy trên Apache Tomcat 10.1 (hỗ trợ Jakarta EE 10 / Servlet 6.0)
FROM tomcat:10.1-jdk17-temurin
RUN rm -rf /usr/local/tomcat/webapps/*
COPY --from=build /app/lib/*.jar /usr/local/tomcat/lib/
COPY --from=build /app/target/*.war /usr/local/tomcat/webapps/ROOT.war

# Cho phép Tomcat đọc biến môi trường ${DB_URL}, ${DB_USER}, ${DB_PASSWORD} trong context.xml
ENV CATALINA_OPTS="-Dorg.apache.tomcat.util.digester.PROPERTY_SOURCE=org.apache.tomcat.util.digester.EnvironmentPropertySource"

EXPOSE 8080
CMD ["catalina.sh", "run"]
