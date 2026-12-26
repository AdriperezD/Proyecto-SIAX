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
main.jcm (fijo) ──► artefacto Configuracion ── publica estrategia, variante, semilla, reparto[*]...
                └─► agente lanzador
                        │ crea ZonaCatastrofe(semilla), Recolector y CalculadoraShapley[*]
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
       resuelto(Foco) ──► responsable de la coalición [*]
                          (coordinador en la centralizada, iniciador en la descentralizada)
                        ▼
       reparto.asl: repartir(Foco, Coalicion, Criterio) en CalculadoraShapley [*]
                        │  ◄── PUNTO DE CONVERGENCIA 2 (mismo plan en las dos variantes)
                        ├──► pagos + núcleo ──► registrar(evento) en Recolector
                        └──► tell pago(Foco, Cantidad) a cada miembro
                        ▼
       ronda_terminada ──► lanzador: registrar los focos cerrados y exportar(fichero) en Recolector
                                        → resultados/<estrategia>_<heterogeneidad>_s<semilla>_u<unidades>_f<focos>.csv → .stopMAS
```