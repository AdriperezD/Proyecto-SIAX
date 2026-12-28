# Entorno completo del proyecto: Java 21, Gradle, JaCaMo y el sistema ya compilado. El uso está en el README.
FROM eclipse-temurin:21-jdk

WORKDIR /app
# Fuera del directorio personal, para que la caché sirva con cualquier usuario (docker run --user).
ENV GRADLE_USER_HOME=/opt/gradle

COPY gradlew build.gradle settings.gradle .jcm-deps.gradle experimentos.gradle main.jcm logging.properties ./
COPY gradle gradle
COPY src src

# Descarga todas las dependencias, compila y pasa los tests JUnit. Los permisos se cambian en el mismo paso para no
# guardar dos veces la caché. El sed quita los finales de línea de Windows, con los que gradlew no funciona. Se borra
# la carpeta daemon porque Gradle exige que sea del usuario que lo ejecuta: así la crea cada uno.
RUN sed -i 's/\r$//' gradlew && chmod +x gradlew \
    && ./gradlew --no-daemon build -x testJaCaMo \
    && rm -rf /opt/gradle/daemon \
    && mkdir -p log resultados \
    && chmod -R a+rwX /app /opt/gradle

# Sin conexión: lo necesario ya está en la imagen.
ENTRYPOINT ["./gradlew", "--no-daemon", "--offline"]
CMD ["run"]
