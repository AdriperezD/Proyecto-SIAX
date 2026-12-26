## Lanzamiento del programa

```bash
./gradlew run -Pestrategia=voraz        -Psemilla=7   # centralizada
./gradlew run -Pestrategia=exhaustiva   -Psemilla=7   # centralizada
./gradlew run -Pestrategia=aleatoria    -Psemilla=7   # centralizada
./gradlew run -Pestrategia=contract_net -Psemilla=7   # descentralizada
./gradlew run -Pestrategia=contract_net -Psemilla=7 -Punidades=12 -Pfocos=4
.gradlew run -Pestrategia=contract_net -Psemilla=7 -Punidades=12 -Pfocos=4 -Preparto=shapley
```

La variante se deduce de la estrategia introducida en los parámetros. Una estrategia desconocida (`-Pestrategia=idp`) se rechaza con un error y el SMA se detiene.

## Flujo

```
-P... (Gradle) ──► propiedades del sistema rescate.*
                        │
main.jcm (fijo) ──► artefacto Configuracion ── publica estrategia, variante, semilla, reparto...
                └─► agente lanzador
                        │ crea ZonaCatastrofe(semilla), Recolector y CalculadoraShapley(semilla)
                        │ crea agentes SEGÚN LA VARIANTE:
                        │   centralizada    → coordinador + unidades con unidad_centralizada.asl
                        │   descentralizada →               unidades con unidad_descentralizada.asl
                        ▼
      cada agente entra en la zona y avisa (registrarListo) ──► ronda_abierta
                        │
        ┌───────────────┴─────────────────┐
  centralizada                       descentralizada
  unidad --tell libre--► coordinador  iniciador --cfp--► unidades
  rescate.csg.formar(estrategia)      unidades --propuesta/rechazo--► iniciador
                                      rescate.cnet.seleccionar
        └───────────────┬─────────────────┘
                        ▼
       achieve adoptar_rol(Foco, Rol)   ◄── PUNTO DE CONVERGENCIA 1 (formación → ejecución)
                        │  (a partir de aquí todo es unidad_comun.asl)
                        ▼
       desplazarse → el líder invoca atender(Coalicion) en la Tarea del foco (Factibilidad común)
                        ▼
       el responsable percibe que se han cerrado todas las tareas asignadas en la ronda
       (el coordinador en la centralizada; en la descentralizada, por decidir)
                        ▼
       reparto.asl: repartir(Coalicion, Foco, Criterio, M) por cada foco resuelto y, al final,
                    comprobarNucleo(Pagos) una vez por ronda, en CalculadoraShapley
                        │  ◄── PUNTO DE CONVERGENCIA 2 (mismo plan en las dos variantes)
                        │      Requiere haber llamado a abrirRonda al formar las coaliciones
                        ├──► registrar(gini(G)) o registrar(pago_negativo), y registrar(error_shapley(E)), por foco
                        ├──► registrar(estabilidad(...)) y registrar(ronda_cerrada) en Recolector
                        └──► tell pago(Foco, Cantidad) a cada miembro [*]
                        ▼
       ronda_terminada ──► lanzador: registrar los focos cerrados y exportar(fichero) en Recolector
                                        → resultados/<estrategia>_<reparto>_<heterogeneidad>_s<semilla>_u<unidades>_f<focos>_m<permutaciones>.csv → .stopMAS
```