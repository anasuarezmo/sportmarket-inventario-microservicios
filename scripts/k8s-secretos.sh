#!/usr/bin/env bash
# Crea o actualiza el Secret sportmarket-secretos desde el .env de la raiz.
# Los valores no se imprimen ni se pasan como argumentos de comando.
set -euo pipefail
raiz="$(cd "$(dirname "$0")/.." && pwd)"
archivo="$raiz/.env"
[ -f "$archivo" ] || { echo "Falta $archivo (copiar .env.example como .env)" >&2; exit 1; }
temporal="$(mktemp)"
trap 'rm -f "$temporal"' EXIT
chmod 600 "$temporal"
for clave in MYSQL_ROOT_PASSWORD JWT_SECRET INTERNAL_TOKEN DJANGO_SECRET_KEY; do
  grep -E "^${clave}=.+" "$archivo" >> "$temporal" || { echo "Falta $clave en el .env" >&2; exit 1; }
done
# Clave de las cuentas <servicio>_user de docker/mysql/init (debe coincidir con ese SQL).
echo "DB_PASSWORD=dev_password" >> "$temporal"
kubectl get namespace sportmarket >/dev/null
kubectl create secret generic sportmarket-secretos --namespace sportmarket \
  --from-env-file="$temporal" --dry-run=client -o yaml | kubectl apply -f -
