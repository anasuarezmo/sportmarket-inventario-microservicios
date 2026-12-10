# Pruebas de carga en Kubernetes (Entrega 4) - Edwin

Las 15 pruebas del `locustfile.py` se ejecutaron contra el API Gateway del clúster
(NodePort 30080), con una réplica de cada servicio, usando `ejecutar_k8s.sh`.

    bash pruebas/edwin/ejecutar_k8s.sh <etiqueta>

El script pide el login del administrador una sola vez (sin guardarlo) y lanza tres
corridas: carga (10 usuarios, 2 min), pico (50 usuarios, 2 min) y estrés (150 usuarios, 3 min).
Los CSV y los informes HTML quedan en `resultados_k8s/<etiqueta>_<corrida>*`.

## Antes y después de la optimización

Problema detectado en la línea base (`1replica`): las escrituras de Inventario (entrada,
salida y traslado) respondían HTTP 500 con `ER_LOCK_DEADLOCK` cuando varios usuarios
movían el mismo saldo a la vez; MySQL abortaba una de las transacciones.

Optimización (PR #34): la transacción se repite completa, hasta 3 veces con espera
creciente, solo cuando el error es un deadlock. Cualquier otro error sigue haciendo
rollback y se propaga. Imagen desplegada: `sportmarket-inventario:1.1` (PR #35).

| Corrida | Etiqueta | Peticiones | Fallos | Mediana | p95 | Req/s |
|---|---|---|---|---|---|---|
| Carga (10) | antes | 1161 | 0 (0,00 %) | 8 ms | 40 ms | 9,7 |
| Carga (10) | después | 1154 | 0 (0,00 %) | 8 ms | 45 ms | 9,7 |
| Pico (50) | antes | 5852 | 6 (0,10 %) | 7 ms | 32 ms | 49,1 |
| Pico (50) | después | 5769 | 0 (0,00 %) | 7 ms | 36 ms | 48,4 |
| Estrés (150) | antes | 26047 | 38 (0,15 %) | 5 ms | 32 ms | 145,2 |
| Estrés (150) | después | 25977 | 0 (0,00 %) | 6 ms | 33 ms | 144,9 |

Conclusión: el arreglo elimina los errores 500 en las escrituras concurrentes (44 antes,
0 después). La latencia y el rendimiento no cambian de forma apreciable, porque el
cuello de botella era de corrección y no de capacidad: incluso con 150 usuarios el
p95 se mantiene por debajo de 50 ms. Se cumplen los criterios del proyecto
(errores menores al 1 % y p95 menor a 2 s).

Nota: el reintento es silencioso, por lo que los logs del servicio ya no muestran los
deadlocks que MySQL sigue abortando internamente.
