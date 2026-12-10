#!/usr/bin/env bash
# Carga los datos base de la demo en Kubernetes (categorias, productos, bodegas y existencias),
# siempre a traves del Gateway. Uso (desde la raiz del repo): bash scripts/k8s-datos-demo.sh
# Pide el correo y la contrasena del administrador (no se muestran ni se guardan);
# tambien se pueden pasar con LOGIN_EMAIL y LOGIN_PASSWORD.
# Solo carga si aun no hay productos ni bodegas, para no duplicar datos ni desordenar los id.
G=${GATEWAY:-http://$(minikube ip -p sportmarket 2>/dev/null):30080}
J="Content-Type: application/json"

if [ -z "${LOGIN_EMAIL:-}" ]; then read -rp 'Correo del administrador: ' LOGIN_EMAIL; fi
if [ -z "${LOGIN_PASSWORD:-}" ]; then read -rsp 'Contrasena: ' LOGIN_PASSWORD; echo; fi

ADM=$(EMAIL="$LOGIN_EMAIL" CLAVE="$LOGIN_PASSWORD" python3 - "$G" <<'PY'
import json, os, sys, urllib.request
req = urllib.request.Request(sys.argv[1] + "/api/auth/login",
    data=json.dumps({"email": os.environ["EMAIL"], "contrasena": os.environ["CLAVE"]}).encode(),
    headers={"Content-Type": "application/json"})
try:
    print(json.load(urllib.request.urlopen(req, timeout=10))["token"])
except Exception:
    sys.exit(1)
PY
) || { echo "No se pudo iniciar sesion como administrador en $G"; exit 1; }
unset LOGIN_PASSWORD

total() { curl -s "$G/api/$1" -H "Authorization: Bearer $ADM" | python3 -c "import sys,json;print(json.load(sys.stdin)['total'])"; }
id_de() { python3 -c 'import sys,json
d=json.load(sys.stdin)
if isinstance(d.get("id"),int): print(d["id"])
else:
    for v in d.values():
        if isinstance(v,dict) and isinstance(v.get("id"),int): print(v["id"]); break'; }

crear() { # descripcion ruta cuerpo -> deja el id creado en ID
  local r cod cuerpo
  r=$(curl -s -w '\n%{http_code}' -X POST "$G$2" -H "Authorization: Bearer $ADM" -H "$J" -d "$3")
  cod=${r##*$'\n'}; cuerpo=${r%$'\n'*}
  if [ "$cod" = "201" ] || [ "$cod" = "200" ]; then
    ID=$(printf '%s' "$cuerpo" | id_de); echo "OK     $1 (id $ID)"
  else
    echo "FALLO  $1 (HTTP $cod): $(printf '%s' "$cuerpo" | head -c 200)"; exit 1
  fi
}
entrada() { # producto bodega cantidad
  crear "Existencias: producto $1, bodega $2, $3 unidades" /api/inventario/entradas \
    "{\"operacion_id\":\"$(uuidgen)\",\"producto_id\":$1,\"bodega_destino_id\":$2,\"cantidad_movimiento\":$3,\"origen_movimiento\":\"MANUAL\"}"
}

echo "Gateway: $G"
if [ "$(total productos)" != "0" ] || [ "$(total bodegas)" != "0" ]; then
  echo "Ya hay productos o bodegas cargados; no se carga nada para no duplicar."; exit 0
fi

echo "== Categorias =="
crear "Categoria Balones" /api/categorias '{"nombre":"Balones","descripcion":"Balones deportivos"}'; C1=$ID
crear "Categoria Ropa deportiva" /api/categorias '{"nombre":"Ropa deportiva","descripcion":"Camisetas y uniformes"}'; C2=$ID
crear "Categoria Calzado" /api/categorias '{"nombre":"Calzado","descripcion":"Calzado deportivo"}'; C3=$ID

echo "== Productos (el producto 2 es el que usa el humo) =="
crear "Producto 1: Balon de futbol N5" /api/productos "{\"codigo_producto\":\"BAL-001\",\"nombre_producto\":\"Balon de futbol N5\",\"categoria_id\":$C1,\"unidad_medida\":\"UND\",\"precio_venta\":85000}"; P1=$ID
crear "Producto 2: Camiseta deportiva" /api/productos "{\"codigo_producto\":\"CAM-001\",\"nombre_producto\":\"Camiseta deportiva\",\"categoria_id\":$C2,\"unidad_medida\":\"UND\",\"precio_venta\":55000}"; P2=$ID
crear "Producto 3: Zapatillas de running" /api/productos "{\"codigo_producto\":\"ZAP-001\",\"nombre_producto\":\"Zapatillas de running\",\"categoria_id\":$C3,\"unidad_medida\":\"PAR\",\"precio_venta\":210000}"; P3=$ID

echo "== Bodegas (la bodega 1 es la que usa el humo) =="
crear "Bodega 1: Principal" /api/bodegas '{"codigo":"BOD-001","nombre":"Bodega Principal","direccion":"Calle 10 # 20-30","ciudad":"Bogota"}'; B1=$ID
crear "Bodega 2: Norte" /api/bodegas '{"codigo":"BOD-002","nombre":"Bodega Norte","direccion":"Carrera 15 # 100-20","ciudad":"Bogota"}'; B2=$ID

echo "== Existencias iniciales =="
entrada $P1 $B1 120
entrada $P2 $B1 80
entrada $P3 $B1 40
entrada $P1 $B2 60
entrada $P2 $B2 30

echo
if [ "$P2" != "2" ] || [ "$B1" != "1" ]; then
  echo "AVISO: el producto 2 quedo con id $P2 y la bodega 1 con id $B1; el humo espera 2 y 1."
else
  echo "Datos de la demo cargados: producto 2 y bodega 1 listos para el humo."
fi
