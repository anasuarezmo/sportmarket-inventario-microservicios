#!/usr/bin/env bash
# Pruebas de carga de Edwin contra el API Gateway de Kubernetes (NodePort 30080).
# Uso (desde la raiz del repo): bash pruebas/edwin/ejecutar_k8s.sh <etiqueta>
# La etiqueta identifica la configuracion probada, por ejemplo 1replica o 3replicas.
# Corre tres pruebas seguidas con los 15 escenarios de locustfile.py: carga (10 usuarios, 2 min),
# pico (50 usuarios, 2 min) y estres (150 usuarios, 3 min). Guarda los resultados en pruebas/edwin/resultados_k8s/.
# Pide el correo y la contrasena del administrador (no se muestran ni se guardan); el token dura 60 minutos.
set -euo pipefail
ETIQUETA=${1:?Uso: bash pruebas/edwin/ejecutar_k8s.sh <etiqueta>}
G=${GATEWAY:-http://$(minikube ip -p sportmarket):30080}
DIR="$PWD/pruebas/edwin"
mkdir -p "$DIR/resultados_k8s"

read -rp 'Correo del administrador: ' E
read -rsp 'Contrasena: ' P; echo
CUERPO=$(python3 -c 'import json,sys; print(json.dumps({"email":sys.argv[1],"contrasena":sys.argv[2]}))' "$E" "$P")
TOKEN=$(curl -s -X POST "$G/api/auth/login" -H 'Content-Type: application/json' -d "$CUERPO" | python3 -c 'import sys,json; print(json.load(sys.stdin)["token"])') || { echo "No se pudo iniciar sesion"; exit 1; }
export TOKEN
unset P CUERPO E

correr() { # nombre usuarios tasa duracion
  echo "== ${ETIQUETA} / $1: $2 usuarios, $3 por segundo, $4 =="
  docker run --rm --network host --user "$(id -u):$(id -g)" \
    -e TOKEN="$TOKEN" -e PRODUCTO_ID=2 \
    -v "$DIR:/mnt/locust" locustio/locust \
    -f /mnt/locust/locustfile.py --host "$G" \
    --headless -u "$2" -r "$3" -t "$4" \
    --csv "/mnt/locust/resultados_k8s/${ETIQUETA}_$1" \
    --html "/mnt/locust/resultados_k8s/${ETIQUETA}_$1.html" 2>&1 | tail -n 22 || true
}

correr carga 10 2 2m
correr pico 50 10 2m
correr estres 150 15 3m
echo "Resultados en pruebas/edwin/resultados_k8s/ (prefijo ${ETIQUETA}_)"
