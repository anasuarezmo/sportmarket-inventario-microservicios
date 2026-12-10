#!/usr/bin/env bash
# Levanta el cluster de Minikube "sportmarket" (si esta detenido) y espera a que todos los Pods esten listos.
# Uso (desde la raiz del repo): bash scripts/k8s-iniciar.sh
set -euo pipefail
PERFIL=sportmarket
NS=sportmarket

estado=$(minikube status -p "$PERFIL" --format '{{.Host}}' 2>/dev/null || true)
if [ "$estado" != "Running" ]; then
  echo "Iniciando Minikube (perfil $PERFIL)..."
  minikube start -p "$PERFIL"
  sleep 20
else
  echo "Minikube ya esta en marcha."
fi
kubectl config use-context "$PERFIL" >/dev/null

echo "Esperando a que los Pods esten listos (hasta 5 minutos)..."
kubectl wait --for=condition=Ready pod --all -n "$NS" --timeout=300s
kubectl get pods -n "$NS"

URL="http://$(minikube ip -p "$PERFIL"):30080"
echo
echo "API Gateway: $URL"
curl -s "$URL/health"; echo
