# Kubernetes

Despliegue del sistema de gestión de inventarios de SportMarket S.A.S. en un clúster local de Minikube. Es el mismo sistema de la Entrega 3 (API Gateway y siete microservicios con su propia base de datos en una instancia de MySQL), ahora orquestado con Kubernetes. Todo el tráfico entra por el API Gateway.

## Arquitectura

| Recurso | Descripción |
|---|---|
| Namespace `sportmarket` | Aísla todos los recursos del sistema |
| ConfigMap `sportmarket-config` | Direcciones de los servicios (nombres DNS de cada Service) y parámetros no secretos |
| Secret `sportmarket-secretos` | Contraseñas y claves; se crea con un script a partir del `.env`, nunca se sube al repositorio |
| MySQL | Deployment con un volumen persistente de 2 GiB (`mysql-data`) y Service interno |
| 7 microservicios | Un Deployment y un Service `ClusterIP` por servicio, con probes sobre `/health` y límites de memoria |
| API Gateway | Deployment y Service `NodePort` 30080: es el único servicio accesible desde fuera del clúster |

| Servicio | Puerto interno | Tecnología |
|---|---|---|
| api-gateway | 8080 (NodePort 30080) | Node.js |
| usuarios | 5001 | Python (Flask) |
| bodegas | 5002 | Python (Flask) |
| catalogo | 3003 | Node.js |
| inventario | 3004 | Node.js |
| compras | 8005 | Python (Django) |
| devoluciones | 5006 | Python (Flask) |
| reportes | 5007 | Python (Flask) |
| mysql | 3306 | MySQL |

Los servicios se encuentran por el nombre de su Service (por ejemplo `http://inventario:3004`), igual que en Docker Compose. Los servicios rechazan llamadas sin el token interno, que solo agrega el Gateway.

## Estructura de la carpeta

    kubernetes/
      00-namespace.yaml
      01-configuracion/   configmap.yaml, secreto.yaml.example (plantilla sin valores reales)
      02-mysql/           init-configmap.yaml, mysql.yaml
      03-servicios/       un archivo por servicio (Deployment + Service)
    scripts/              k8s-iniciar.sh, k8s-secretos.sh, k8s-esquemas.sh, k8s-crear-admin.sh, k8s-datos-demo.sh

## Requisitos

- Docker, `minikube` y `kubectl` instalados.
- Unos 4 CPU y 3,5 GB de memoria libres para el clúster, y espacio en disco para las imágenes.
- El archivo `.env` en la raíz del repositorio (copiar `.env.example` y completar `MYSQL_ROOT_PASSWORD`, `JWT_SECRET`, `INTERNAL_TOKEN` y `DJANGO_SECRET_KEY`).

## Instalación desde cero

Todos los comandos se ejecutan desde la raíz del repositorio.

1. Crear el clúster:
   `minikube start -p sportmarket --driver=docker --container-runtime=containerd --cpus=4 --memory=3500`
2. Crear el namespace: `kubectl apply -f kubernetes/00-namespace.yaml`
3. Crear el Secret desde el `.env` (los valores no se imprimen): `bash scripts/k8s-secretos.sh`
4. Crear el ConfigMap: `kubectl apply -f kubernetes/01-configuracion/configmap.yaml`
5. Desplegar MySQL y esperar a que esté listo:
   `kubectl apply -f kubernetes/02-mysql/`
   `kubectl rollout status deployment/mysql -n sportmarket --timeout=180s`
6. Crear las tablas de Usuarios, Bodegas, Devoluciones y Compras (Catálogo, Inventario y Reportes las crean solos): `bash scripts/k8s-esquemas.sh`
7. Construir las imágenes dentro del clúster (etiqueta fija `1.0`):
   `for s in usuarios bodegas catalogo inventario compras devoluciones reportes gateway; do minikube image build -p sportmarket -t sportmarket-$s:1.0 -f docker/$s/Dockerfile .; done`
   Inventario se despliega con la etiqueta `1.1` (incluye el reintento por deadlock): `minikube image build -p sportmarket -t sportmarket-inventario:1.1 -f docker/inventario/Dockerfile .`
8. Desplegar los servicios y el Gateway: `kubectl apply -f kubernetes/03-servicios/`
9. Esperar a que todo esté listo: `kubectl wait --for=condition=Ready pod --all -n sportmarket --timeout=300s`
10. Crear el administrador inicial (pide correo y contraseña por teclado): `bash scripts/k8s-crear-admin.sh`
11. Cargar los datos base de la demo (pide las credenciales del administrador): `bash scripts/k8s-datos-demo.sh`
12. Verificar el sistema completo con la prueba de humo (52 comprobaciones, siempre por el Gateway):
    `GATEWAY=http://$(minikube ip -p sportmarket):30080 bash pruebas/edwin/humo_compose.sh`

La URL del Gateway es `http://<ip de minikube>:30080` (se obtiene con `minikube ip -p sportmarket`). El inicio de sesión es `POST /api/auth/login` con `{"email": "...", "contrasena": "..."}`.

## Uso diario

- Levantar el clúster y esperar a que todo esté listo: `bash scripts/k8s-iniciar.sh`
- Detener sin perder datos: `minikube stop -p sportmarket`
- Los datos de MySQL viven en el volumen persistente y sobreviven a reinicios. `minikube delete -p sportmarket` borra el clúster y sus datos.
- Logs de un servicio: `kubectl logs deploy/<servicio> -n sportmarket --tail=50`. Cada respuesta del Gateway incluye `X-Correlation-ID` para rastrear una petición.
- Estado general: `kubectl get pods -n sportmarket`

## Guion de comandos de la demostración

1. Estado del sistema: `kubectl get pods,svc -n sportmarket` y `kubectl get pvc -n sportmarket`
2. Entrada única: `curl http://$(minikube ip -p sportmarket):30080/health` y la prueba de humo (paso 12 de la instalación).
3. Escalado: `kubectl scale deployment/inventario --replicas=3 -n sportmarket`, luego `kubectl get pods -l app=inventario -n sportmarket -o wide` y `kubectl get endpoints inventario -n sportmarket` (el Service reparte entre tres Pods).
4. Autorreparación: borrar un Pod de Inventario (`kubectl delete pod <nombre> -n sportmarket`) y ver cómo Kubernetes crea otro mientras el Gateway sigue respondiendo `200`.
5. Actualización progresiva: construir la versión 1.2 (`minikube image build -p sportmarket -t sportmarket-inventario:1.2 -f docker/inventario/Dockerfile .`), aplicarla con `kubectl set image deployment/inventario inventario=sportmarket-inventario:1.2 -n sportmarket` y seguirla con `kubectl rollout status deployment/inventario -n sportmarket`.
6. Actualización fallida y rollback: aplicar una imagen inexistente (`...inventario:9.9`), comprobar que los Pods anteriores siguen sirviendo y volver atrás con `kubectl rollout undo deployment/inventario -n sportmarket`. El historial se ve con `kubectl rollout history deployment/inventario -n sportmarket`.
7. Persistencia: contar filas en las bases, borrar el Pod de MySQL (`kubectl delete pod -l app=mysql -n sportmarket`), esperar al nuevo Pod y repetir el conteo: los datos son idénticos.
8. Volver al estado del repositorio: `kubectl apply -f kubernetes/03-servicios/inventario.yaml`

## Seguridad

- Solo el Gateway se expone fuera del clúster; los demás servicios son `ClusterIP`.
- Las contraseñas y claves viven en el Secret, creado desde el `.env`, que está en `.gitignore`. El archivo `secreto.yaml.example` es solo una plantilla sin valores reales.
- Los servicios exigen el token interno en cada llamada y las rutas internas (`/api/interno/*`) no se publican por el Gateway.

## Alcance y limitaciones

- Es un clúster de un solo nodo (Minikube) pensado para desarrollo y demostración, no para producción.
- Las imágenes se construyen dentro del clúster con etiqueta fija `1.0` (Inventario usa `1.1`, con el arreglo de deadlock); no hay un registro de imágenes.
- MySQL es una única instancia con un volumen, sin replicación. Las contraseñas de las bases son de desarrollo.
- El escalado se demuestra sobre Inventario; los demás servicios también admiten más réplicas con el mismo comando.
