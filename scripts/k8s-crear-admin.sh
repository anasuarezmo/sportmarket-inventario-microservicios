#!/usr/bin/env bash
# Crea el administrador inicial en Usuarios dentro de Kubernetes. La contrasena se pide por teclado y no se guarda.
# Requiere el Deployment usuarios en marcha y los esquemas aplicados (scripts/k8s-esquemas.sh).
set -euo pipefail

read -rp 'Correo del administrador: ' ADMIN_EMAIL
read -rsp 'Contrasena del administrador (8-72 caracteres): ' ADMIN_PASSWORD; echo
# Los datos viajan por la entrada estandar para que no queden en la lista de procesos.
printf '%s\n%s\n' "$ADMIN_EMAIL" "$ADMIN_PASSWORD" | kubectl exec -i -n sportmarket deploy/usuarios -- \
  sh -c 'IFS= read -r ADMIN_EMAIL; IFS= read -r ADMIN_PASSWORD; export ADMIN_EMAIL ADMIN_PASSWORD; exec python -m app.bootstrap'
unset ADMIN_PASSWORD
