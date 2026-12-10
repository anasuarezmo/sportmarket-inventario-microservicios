# Docker

Contenerización del sistema de gestión de inventarios de SportMarket S.A.S. El `docker-compose.yml` de la raíz levanta el API Gateway, los siete microservicios y MySQL. Las mismas imágenes se usan en Kubernetes (ver `kubernetes/README.md`).

## Contenido

- `<servicio>/Dockerfile`: una imagen por componente (`usuarios`, `bodegas`, `catalogo`, `inventario`, `compras`, `devoluciones`, `reportes` y `gateway`). Los Dockerfile se construyen siempre con la raíz del repositorio como contexto, porque copian las carpetas `microservicios/` y `api-gateway/`.
- `mysql/init/01-crear-bases.sql`: crea las bases de datos y los usuarios de cada servicio la primera vez que arranca MySQL.

## Cómo ejecutarlo con Docker Compose

Requiere Docker con Docker Compose. Desde la raíz del repositorio:

1. Crear el archivo `.env` a partir de `.env.example` y completar los valores (`MYSQL_ROOT_PASSWORD`, `JWT_SECRET`, `INTERNAL_TOKEN` y `DJANGO_SECRET_KEY`).
2. Levantar todo: `docker compose up -d --build`
3. Crear las tablas de Usuarios, Bodegas, Devoluciones y Compras: `./scripts/aplicar-esquemas.sh`
4. Crear el administrador inicial (pide correo y contraseña por teclado): `./scripts/crear-admin.sh`
5. Probar el sistema por el Gateway: `http://localhost:8080`

Cada servicio declara un healthcheck y Compose los arranca en el orden de sus dependencias. Solo el Gateway publica un puerto (8080); la base de datos y los demás servicios son accesibles únicamente por la red interna de Docker. Los datos de MySQL se guardan en el volumen `mysql_data`.

- Detener sin perder datos: `docker compose stop`
- Borrar también la base de datos (volumen): `docker compose down -v`

## Construir una imagen suelta

Desde la raíz del repositorio, por ejemplo para el Gateway:

    docker build -f docker/gateway/Dockerfile -t sportmarket-gateway .

## Relación con Kubernetes

Kubernetes usa los mismos Dockerfile. Las imágenes se construyen dentro del clúster de Minikube con `minikube image build` y la etiqueta fija `1.0` (por ejemplo `sportmarket-inventario:1.0`). El paso a paso está en `kubernetes/README.md`.
