#!/bin/sh
# Ejecuta el proyecto con Docker, sin instalar Java. Para Linux y Mac; en Windows, ver el README.
# Los argumentos son los de ./gradlew; sin ninguno, lanza una simulación con los valores por defecto. Por ejemplo:
#   ./rescate.sh run -Pestrategia=voraz -Psemilla=7
set -e
cd "$(dirname "$0")"
# Si la creara Docker, en Linux sería de root.
mkdir -p resultados
# Solo tarda la primera vez y cuando cambia el código: si no, Docker reutiliza la imagen.
docker build -t rescate .
exec docker run --rm --user "$(id -u):$(id -g)" -v "$PWD/resultados:/app/resultados" rescate "$@"
