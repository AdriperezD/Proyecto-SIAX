## Lanzamiento del programa

```bash
./gradlew run -Pestrategia=voraz        -Psemilla=7   # centralizada
./gradlew run -Pestrategia=exhaustiva   -Psemilla=7   # centralizada
./gradlew run -Pestrategia=aleatoria    -Psemilla=7   # centralizada
./gradlew run -Pestrategia=contract_net -Psemilla=7   # descentralizada
./gradlew run -Pestrategia=contract_net -Psemilla=7 -Punidades=12 -Pfocos=4
./gradlew run -Pestrategia=contract_net -Psemilla=7 -Punidades=12 -Pfocos=4 -Preparto=shapley
./gradlew run -Pestrategia=voraz        -Psemilla=7 -Pfocos=5 -Pfallos=0.3   # con averías
```

La variante se deduce de la estrategia introducida en los parámetros. Una estrategia desconocida (`-Pestrategia=idp`) se rechaza con un error y el SMA se detiene.

## Flujo

```
-P... (Gradle) ──► propiedades del sistema rescate.*
                        │
main.jcm (fijo) ──► artefacto Configuracion ── publica estrategia, variante, semilla, reparto...
                └─► agente lanzador
                        │ crea ZonaCatastrofe(semilla, fallos), Recolector y CalculadoraShapley(semilla)
                        │ crea agentes SEGÚN LA VARIANTE:
                        │   centralizada    → coordinador + unidades con unidad_centralizada.asl
                        │   descentralizada →               unidades con unidad_descentralizada.asl
                        ▼
      programarFocos(F) sortea cuándo aparecen los focos; cada unidad entra en la zona
                        ▼
      cada unidad termina el instante con avanzarTiempo ◄──────────────────────────────┐
                        │ cuando han terminado todas:                                  │
                        │   sin ronda → tau + 1: mover, caducar focos y atender ───────┤
                        │   con ronda (focos nuevos, o unidades liberadas y focos      │
                        │   pendientes) → publica ronda(R, Tau) sin avanzar el tiempo  │
                        │     ocupadas → terminan otra vez ────────────────────────────┤
                        │     libres   → forman coaliciones y, al tener respuesta, ────┘
                        ▼                terminan
                        │
        ┌───────────────┴─────────────────┐
  centralizada                       descentralizada
  unidad --tell libre(I, R)--► coordinador  iniciador --cfp--► unidades
  rescate.csg.formar(estrategia)      unidades --propuesta/sin_propuesta--► iniciador
                                      rescate.csg.formar(voraz) con las propuestas de su foco
                                      iniciador --aceptada/rechazada/desierto--► unidades
                                      unidades --confirma/renuncia--► iniciador
                                      si alguna renuncia, el iniciador repite el cfp
        └───────────────┬─────────────────┘
                        ▼
       adoptar_rol(Foco, Rol)   ◄── PUNTO DE CONVERGENCIA 1 (formación → ejecución)
                        │  (a partir de aquí todo es unidad_comun.asl)
                        ▼
       cada unidad adopta su rol en el grupo coalicion_<foco>_<ronda>, creado antes de asignar el foco, y se
       compromete con sus misiones del esquema atender_<foco>_<ronda>
                        ▼
       obligaciones: desplazarse → intervenir → informar: el líder invoca atender(Coalicion) en la Tarea
                     del foco (Factibilidad común)
       si se avería algún miembro: al llegar los demás, el líder (o el de menor id, si falta él) atiende con ellos.
                     No bastan, porque la coalición es minimal: la zona publica coalicion_fallida(R, Foco), el
                     foco vuelve a estar pendiente y ellos quedan libres
                        ▼
       al cerrarse el foco o fallar la coalición, quien creó el grupo lo disuelve. Si no se ha resuelto, antes añade vencido(esquema)
       y registra en Recolector las obligaciones incumplidas
                        ▼
       el responsable percibe que han concluido todas las coaliciones asignadas en la ronda
       (el coordinador en la centralizada; el lanzador en la descentralizada)
                        ▼
       reparto.asl: repartir(Coalicion, Foco, Criterio, M) por cada foco resuelto y, al final,
                    comprobarNucleo(Pagos) una vez por ronda, en CalculadoraShapley
                        │  ◄── PUNTO DE CONVERGENCIA 2 (mismo plan en las dos variantes)
                        │      Requiere haber llamado a abrirRonda al formar las coaliciones
                        ├──► registrar(gini(G)) o registrar(pago_negativo), y registrar(error_shapley(E)), por foco
                        ├──► registrar(estabilidad(...)) y registrar(ronda_cerrada) en Recolector
                        └──► tell pago(Foco, Cantidad) a cada miembro [*]
                        ▼
       sin focos activos ni por aparecer, con todas las rondas cerradas y las coaliciones disueltas ──► lanzador: registrar los focos cerrados y exportar(fichero) en Recolector
                                        → resultados/<estrategia>_<reparto>_<heterogeneidad>_s<semilla>_u<unidades>_f<focos>_m<permutaciones>_p<fallos>.csv → .stopMAS
```