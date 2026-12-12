# Manual de operación y consulta de logs – SportMarket

**Proyecto:** SportMarket S.A.S.  
**Entrega:** 4  
**Responsable:** Ana María Suárez Moncada  - Edwin Hernan Chenas
**Fecha:** 11 de diciembre de 2026

## 1. Objetivo

Este manual explica cómo verificar el funcionamiento de SportMarket en Kubernetes, consultar los registros de los microservicios y reconocer posibles problemas.

La instalación completa del sistema está documentada en `kubernetes/README.md`. Este documento complementa esas instrucciones con las actividades de operación realizadas durante las pruebas.

## 2. Entorno utilizado

El proyecto se ejecutó en Ubuntu, utilizando Docker, Kubernetes y Minikube.

La configuración utilizada fue:

- Perfil local de Minikube: `sportmarket`.
- Namespace: `sportmarket`.
- Siete microservicios.
- Un API Gateway.
- Una instancia de MySQL.
- Almacenamiento persistente de 2 GiB.

El Gateway permite acceder al sistema mediante el puerto 30080.

## 3. Iniciar el entorno

Para iniciar el clúster local:

```bash
minikube start -p sportmarket
```

Comprobar su estado:

```bash
minikube status -p sportmarket
```

Verificar los componentes desplegados:

```bash
kubectl get pods,svc,pvc -n sportmarket
```

Los Pods deben aparecer en estado `Running` y sus contenedores deben estar listos.

Estos comandos corresponden a la operación de un clúster previamente instalado. La instalación desde cero se encuentra en el README de Kubernetes.

## 4. Verificar el API Gateway

Para comprobar que el Gateway está funcionando:

```bash
curl -i "http://$(minikube ip -p sportmarket):30080/health"
```

La respuesta esperada es HTTP 200 y un estado `UP`.

Esto permite comprobar que el punto de entrada del sistema responde, aunque no garantiza por sí solo que todos los microservicios estén funcionando.

## 5. Consultar los logs

Kubernetes permite revisar los registros generados por los contenedores.

### API Gateway

```bash
kubectl logs deployment/api-gateway -n sportmarket --tail=30
```

### Bodegas

```bash
kubectl logs deployment/bodegas -n sportmarket --tail=30
```

### Inventario

```bash
kubectl logs deployment/inventario -n sportmarket --tail=30
```

### MySQL

```bash
kubectl logs deployment/mysql -n sportmarket --tail=30
```

Para revisar los registros de un Pod específico:

```bash
kubectl get pods -n sportmarket
kubectl logs NOMBRE_DEL_POD -n sportmarket
```

Debe reemplazarse `NOMBRE_DEL_POD` por el nombre real.

## 6. Identificación de problemas

Cuando un servicio presenta dificultades, primero se debe revisar el estado de sus Pods:

```bash
kubectl get pods -n sportmarket
```

Si un Pod no está funcionando correctamente, podemos consultar sus detalles:

```bash
kubectl describe pod NOMBRE_DEL_POD -n sportmarket
```

También podemos revisar los eventos recientes:

```bash
kubectl get events -n sportmarket --sort-by=.metadata.creationTimestamp
```

Algunos problemas que pueden identificarse son errores al iniciar contenedores, fallos en la configuración, problemas con las imágenes y errores de conexión.

Antes de modificar cualquier Deployment, es importante identificar la causa del problema.

## 7. Evidencias obtenidas

Durante la verificación realizada en Kubernetes se comprobó que el Gateway respondía correctamente mediante su endpoint `/health`.

También se consultaron los logs de Bodegas.

En los registros observados aparecieron solicitudes de comprobación de salud con respuesta:

```text
GET /health HTTP/1.1 200
```

Estas respuestas indican que el servicio atendió correctamente las solicitudes registradas.

No se identificaron errores en las líneas consultadas.

## 8. Detener Minikube

Para detener el clúster local sin eliminarlo:

```bash
minikube stop -p sportmarket
```

Los recursos y los datos almacenados en el volumen persistente se conservan para el siguiente inicio, siempre que no se elimine el clúster ni su almacenamiento.

## 9. Recomendaciones

Antes de realizar cambios, se recomienda comprobar el estado de los Pods y consultar sus registros.

También es importante evitar compartir contraseñas, tokens de autenticación y archivos de configuración con información sensible.

Los comandos de este manual permiten revisar el funcionamiento del sistema sin modificar el código de los microservicios.

## 10. Conclusión

La consulta de logs es útil para verificar el funcionamiento de los componentes e identificar posibles errores.

Durante las comprobaciones realizadas se observó que Bodegas respondió correctamente a las solicitudes de salud y que el Gateway estaba disponible.

Estas herramientas facilitan el seguimiento del sistema durante su ejecución en Kubernetes.