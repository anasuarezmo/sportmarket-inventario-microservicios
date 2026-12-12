# Arquitectura final de SportMarket en Kubernetes

## 1. Diagrama de arquitectura

El sistema SportMarket utiliza una arquitectura de microservicios
desplegada en un clúster local de Kubernetes mediante Minikube.

El API Gateway es el único punto de entrada externo.

```mermaid
flowchart TB
    Cliente["Cliente / Locust"]

    subgraph K8S["Kubernetes - Minikube"]
        direction TB

        subgraph NS["Namespace: sportmarket"]
            direction TB

            GW["API Gateway<br/>Node.js<br/>NodePort 30080<br/>Puerto interno 8080"]

            subgraph MS["Microservicios - ClusterIP"]
                direction LR
                U["Usuarios<br/>Flask - 5001"]
                B["Bodegas<br/>Flask - 5002"]
                C["Catálogo<br/>Node.js - 3003"]
                I["Inventario<br/>Node.js - 3004"]
                CP["Compras<br/>Django - 8005"]
                D["Devoluciones<br/>Flask - 5006"]
                R["Reportes<br/>Flask - 5007"]
            end

            DB[("MySQL<br/>Puerto 3306<br/>Bases de datos de los servicios")]

            PVC[("PVC mysql-data<br/>2 GiB")]

            CM["ConfigMap<br/>sportmarket-config"]
            SEC["Secret<br/>sportmarket-secretos"]

            GW --> U
            GW --> B
            GW --> C
            GW --> I
            GW --> CP
            GW --> D
            GW --> R

            U --> DB
            B --> DB
            C --> DB
            I --> DB
            CP --> DB
            D --> DB
            R --> DB

            PVC --- DB

            CM -.-> GW
            SEC -.-> GW
        end
    end

    Cliente -->|"HTTP - Puerto 30080"| GW
```

## 2. Descripción de la arquitectura

SportMarket utiliza una arquitectura de siete microservicios desplegados en Kubernetes mediante Minikube.

El API Gateway es el único punto de entrada externo y utiliza el puerto 30080.

Los microservicios se comunican mediante servicios internos de tipo ClusterIP y almacenan su información en MySQL.

## 3. Configuración y almacenamiento

- ConfigMap: almacena la configuración no sensible.
- Secret: contiene las credenciales y claves.
- MySQL: utiliza almacenamiento persistente de 2 GiB.
- Namespace: sportmarket.

## 4. Seguridad

El Gateway gestiona la autenticación, autorización y el enrutamiento de solicitudes.

Los microservicios y MySQL no se exponen directamente al exterior.

## 5. Alcance

El despliegue se realizó en un clúster local de Minikube, destinado a desarrollo y pruebas, no a producción.
