# Pruebas de rendimiento con Locust – Entrega 4

**Proyecto:** SportMarket S.A.S.  
**Integrante:** Ana María Suárez Moncada - Edwin Hernan Chenas
**Fecha:** 11 de diciembre de 2026  
**Herramientas:** Locust, Docker, Kubernetes y Minikube.

## 1. Objetivo

Evaluar el rendimiento de los microservicios de SportMarket desplegados en Kubernetes, utilizando Locust para simular diferentes cantidades de usuarios.

También se buscó comparar el comportamiento del microservicio de Bodegas al utilizar una y tres réplicas, y observar cómo responde ante una carga más exigente.

## 2. Metodología

Las pruebas se ejecutaron desde Ubuntu, utilizando Locust y realizando todas las solicitudes a través del API Gateway desplegado en Minikube.

Se reutilizaron los escenarios de lectura desarrollados en la Entrega 3, correspondientes a las siguientes rutas:

- GET /api/bodegas
- GET /api/bodegas/1
- GET /api/usuarios
- GET /api/devoluciones
- GET /api/compras

Primero se realizaron 15 ejecuciones con una réplica de Bodegas. Después se aumentó el número de réplicas a tres y se repitieron los mismos 15 escenarios.

Los perfiles utilizados fueron:

| Perfil | Usuarios virtuales | Duración |
|---|---:|---:|
| Normal | 3 | 20 segundos |
| Pico | 8 | 20 segundos |
| Alta | 15 | 20 segundos |

Finalmente, se realizaron dos pruebas adicionales sobre el listado de Bodegas, utilizando 30 y 60 usuarios durante 45 segundos.

En total se realizaron **32 ejecuciones de Locust**.

Las métricas principales fueron el tiempo promedio de respuesta, el percentil 95 (p95), la cantidad de solicitudes por segundo y el porcentaje de errores.

## 3. Resultados iniciales con una réplica

Las primeras 15 ejecuciones permitieron obtener una referencia del rendimiento del sistema en Kubernetes.

| Servicio | Normal p95 | Pico p95 | Alta p95 |
|---|---:|---:|---:|
| Bodegas (listado) | 190 ms | 310 ms | 370 ms |
| Bodegas (detalle) | 110 ms | 190 ms | 290 ms |
| Usuarios | 110 ms | 230 ms | 320 ms |
| Devoluciones | 130 ms | 170 ms | 290 ms |
| Compras | 58 ms | 110 ms | 150 ms |

En estas ejecuciones no se registraron solicitudes fallidas.

Se observó que, al aumentar la cantidad de usuarios, los tiempos de respuesta también aumentaron. Sin embargo, todas las consultas mantuvieron un p95 inferior a dos segundos.

## 4. Comparación de Bodegas con una y tres réplicas

Para evaluar el efecto del escalado se aumentó el Deployment de Bodegas de una a tres réplicas.

Se mantuvieron las mismas rutas, cantidades de usuarios y duraciones de las pruebas iniciales.

| Consulta | Carga | 1 réplica | 3 réplicas |
|---|---|---:|---:|
| Bodegas listado | Normal | 190 ms | 200 ms |
| Bodegas detalle | Normal | 110 ms | 98 ms |
| Bodegas listado | Pico | 310 ms | 290 ms |
| Bodegas detalle | Pico | 190 ms | 220 ms |
| Bodegas listado | Alta | 370 ms | 380 ms |
| Bodegas detalle | Alta | 290 ms | 300 ms |

Los resultados muestran que aumentar las réplicas no produjo una mejora constante en los tiempos de respuesta.

En algunas consultas el p95 disminuyó, mientras que en otras aumentó ligeramente.

Una posible explicación es que las pruebas se realizaron en un clúster local de un solo nodo, donde las réplicas comparten los recursos disponibles. Además, las cargas iniciales fueron relativamente pequeñas.

Por tanto, no se puede concluir que el escalado haya mejorado el rendimiento general del servicio.

## 5. Pruebas de carga exigente

Posteriormente se realizaron dos pruebas adicionales sobre la ruta GET /api/bodegas, manteniendo tres réplicas del microservicio.

| Métrica | 30 usuarios | 60 usuarios |
|---|---:|---:|
| Duración | 45 segundos | 45 segundos |
| Solicitudes | 1.320 | 2.550 |
| Solicitudes fallidas | 0 | 0 |
| Tiempo promedio | 418 ms | 634 ms |
| p95 | 490 ms | 790 ms |
| Solicitudes por segundo | 29,66 | 56,90 |
| Tiempo máximo | 561 ms | 957 ms |

Con 30 usuarios se alcanzaron aproximadamente 29,66 solicitudes por segundo.

Al aumentar a 60 usuarios, el sistema procesó aproximadamente 56,90 solicitudes por segundo.

El tiempo p95 aumentó de 490 ms a 790 ms, lo cual indica que el aumento de carga también incrementó los tiempos de respuesta.

A pesar de esto, no se registraron solicitudes fallidas y los tiempos continuaron por debajo de dos segundos.

Estas pruebas permitieron evaluar el comportamiento ante una carga mayor, pero no determinaron el punto máximo de saturación del sistema.

## 6. Limitaciones

Las pruebas se realizaron sobre un entorno local de desarrollo, por lo que sus resultados no representan necesariamente el rendimiento que tendría el sistema en producción.

Las mediciones iniciales tuvieron una duración de 20 segundos y cada escenario se ejecutó una vez por configuración.

Además, las pruebas se concentraron en consultas de lectura y no evaluaron operaciones simultáneas de escritura.

La comparación de escalado se centró en Bodegas, ya que fue el microservicio cuya cantidad de réplicas se modificó.

Para obtener conclusiones más sólidas sería necesario repetir los experimentos, utilizar cargas sostenidas durante más tiempo y monitorear el consumo de CPU y memoria.

## 7. Conclusiones

Las pruebas permitieron comprobar que los servicios evaluados respondieron correctamente a las solicitudes realizadas mediante el API Gateway.

En las 32 ejecuciones no se registraron solicitudes fallidas, y los tiempos p95 se mantuvieron por debajo de los dos segundos.

El escalado de Bodegas de una a tres réplicas no mostró una mejora consistente en los tiempos de respuesta bajo las cargas utilizadas.

En las pruebas con 30 y 60 usuarios se observó un aumento de latencia, pero el sistema continuó procesando las solicitudes sin errores.

Estos resultados muestran un funcionamiento estable del sistema en los escenarios evaluados, aunque no permiten afirmar que se haya determinado su capacidad máxima.

Al terminar las pruebas se restauró Bodegas a una réplica, dejando el despliegue en su configuración inicial.

## 8. Evidencias

Los resultados originales de Locust se encuentran en las siguientes carpetas:

**Pruebas iniciales:**

`pruebas/ana/resultados_entrega4/k8s_base/`

**Pruebas con tres réplicas:**

`pruebas/ana/resultados_entrega4/k8s_bodegas_3_replicas/`

**Pruebas de carga exigente:**

`pruebas/ana/resultados_entrega4/k8s_estres_bodegas_3_replicas/`

Los archivos CSV contienen las estadísticas y los registros generados durante cada ejecución.

Las pruebas se realizaron utilizando los scripts `ejecutar_15.sh`, `ejecutar_estres_k8s.sh` y `locustfile.py`, ubicados en `pruebas/ana/`.