#!/usr/bin/env bash
set -Eeuo pipefail

GATEWAY="http://$(minikube ip -p minikube):30080"
DESTINO="pruebas/ana/resultados_entrega4/k8s_estres_bodegas_3_replicas"

mkdir -p "$DESTINO"

# Verificar que Bodegas tenga tres replicas disponibles.
REPLICAS=$(kubectl get deployment bodegas \
  -n sportmarket \
  -o jsonpath='{.status.readyReplicas}')

if [ "$REPLICAS" != "3" ]; then
    echo "ERROR: Bodegas debe tener 3 replicas listas."
    exit 1
fi

# Verificar el Gateway.
curl -fsS --max-time 10 "$GATEWAY/health" > /dev/null

read -r -p "Correo del administrador: " LOGIN_EMAIL
read -r -s -p "Contrasena: " LOGIN_PASSWORD
echo

export LOGIN_EMAIL LOGIN_PASSWORD

# Obtener JWT sin mostrarlo.
LOCUST_TOKEN=$(python3 - <<'PY'
import os
import json
import urllib.request

url = os.environ["GATEWAY"] + "/api/auth/login"

datos = json.dumps({
    "email": os.environ["LOGIN_EMAIL"],
    "contrasena": os.environ["LOGIN_PASSWORD"]
}).encode()

req = urllib.request.Request(
    url,
    data=datos,
    headers={"Content-Type": "application/json"},
    method="POST"
)

with urllib.request.urlopen(req, timeout=15) as respuesta:
    resultado = json.load(respuesta)

token = resultado.get("token")

if not token:
    raise RuntimeError("No se obtuvo JWT")

print(token)
PY
)

unset LOGIN_EMAIL LOGIN_PASSWORD
export LOCUST_TOKEN

trap 'unset LOCUST_TOKEN ESCENARIO' EXIT

export ESCENARIO="bodegas_lista"

for USUARIOS in 30 60; do

    echo ""
    echo "================================"
    echo "Prueba: $USUARIOS usuarios"
    echo "Duracion: 45 segundos"
    echo "================================"

    locust \
      -f pruebas/ana/locustfile.py \
      --host "$GATEWAY" \
      --headless \
      --users "$USUARIOS" \
      --spawn-rate 10 \
      --run-time 45s \
      --stop-timeout 5 \
      --only-summary \
      --csv "$DESTINO/bodegas_${USUARIOS}_usuarios" \
      --loglevel ERROR

done

echo ""
echo "Pruebas de carga exigente completadas."
echo "Resultados guardados en $DESTINO"
