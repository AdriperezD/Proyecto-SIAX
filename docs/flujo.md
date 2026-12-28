## Lanzamiento del programa

```bash
./gradlew run -Pestrategia=voraz        -Psemilla=7   # centralizada
./gradlew run -Pestrategia=exhaustiva   -Psemilla=7   # centralizada
./gradlew run -Pestrategia=aleatoria    -Psemilla=7   # centralizada
./gradlew run -Pestrategia=contract_net -Psemilla=7   # descentralizada
./gradlew run -Pestrategia=contract_net -Psemilla=7 -Punidades=12 -Pfocos=4
./gradlew run -Pestrategia=contract_net -Psemilla=7 -Punidades=12 -Pfocos=4 -Preparto=shapley
./gradlew run -Pestrategia=voraz        -Psemilla=7 -Pfocos=5 -Pfallos=0.3   # con averías
./gradlew run -Pestrategia=voraz        -Psemilla=7 -Pfocos=5 -Pholgura=0.5  # con plazos más ajustados
```

La variante se deduce de la estrategia introducida en los parámetros. Una estrategia desconocida, o reconocida pero sin implementar (`-Pestrategia=idp`), detiene el SMA con un error.

## Flujo

```
-P... (Gradle) ──► propiedades del sistema rescate.*
                        │
main.jcm (fijo) ──► artefacto Configuracion ── publica estrategia, variante, semilla, reparto...
                └─► agente lanzador
                        │ crea ZonaCatastrofe(semilla, fallos, holgura), Recolector y CalculadoraShapley(semilla)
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
       adoptar_rol(R, Foco, Rol)   ◄── PUNTO DE CONVERGENCIA 1 (formación → ejecución)
                        │  (a partir de aquí todo es unidad_comun.asl)
                        ▼
       cada unidad adopta su rol en el grupo coalicion_<foco>_<ronda>, creado antes de asignar el foco, y se
       compromete con sus misiones del esquema atender_<foco>_<ronda>
                        ▼
       obligaciones: desplazarse → intervenir → informar: el líder invoca atender(Coalicion) en la Tarea
                     del foco (Factibilidad común)
       si se avería algún miembro de camino, la zona publica coalicion_fallida(R, Foco, Averiadas): el foco vuelve a
                     estar pendiente y los demás se detienen y quedan libres
                        ▼
       al cerrarse el foco o averiarse un miembro, quien creó el grupo lo disuelve. Si no se ha resuelto, antes añade
       vencido(esquema, agente) por cada incumplidor y registra en Recolector las obligaciones incumplidas
                        ▼
       el responsable percibe que han concluido todas las coaliciones asignadas en la ronda
       (el coordinador en la centralizada; el lanzador en la descentralizada)
                        ▼
       reparto.asl: repartir(R, Coalicion, Foco, Criterio, M) por cada foco resuelto y, al final,
                    comprobarNucleo(R, Pagos) una vez por ronda, en CalculadoraShapley
                        │  ◄── PUNTO DE CONVERGENCIA 2 (mismo plan en las dos variantes)
                        │      Requiere haber llamado a abrirRonda al formar las coaliciones
                        ├──► registrar(gini(G)) o registrar(pago_negativo), registrar(estabilidad_interna(B)) y registrar(error_shapley(E)), por foco
                        └──► registrar(estabilidad(...)) y registrar(ronda_cerrada) en Recolector (siempre con el instante: registrar(evento, tau))
                        ▼
       sin focos activos ni por aparecer, con todas las rondas cerradas y las coaliciones disueltas ──► lanzador: registrar los focos cerrados, calcularOptimo(R) y registrar(optimo_ronda(Valor, Optimo)) por ronda, y exportar(fichero) en Recolector
                                        → resultados/<estrategia>_<reparto>_<heterogeneidad>_s<semilla>_u<unidades>_f<focos>_m<permutaciones>_p<fallos>_h<holgura>.csv, y el detalle por evento en resultados/eventos/ → .stopMAS
```