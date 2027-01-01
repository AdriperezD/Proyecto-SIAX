#import "../plantilla.typ": *

= Código fuente relevante <anexo-codigo>

#show raw.where(block: true): set text(size: 8.5pt)

Este anexo recoge los fragmentos en los que se apoyan los resultados: la comprobación de factibilidad, dos de las estrategias y el cálculo del valor de Shapley. Al final se añaden algunos detalles de implementación. Se omiten los comentarios que repiten lo explicado en el Capítulo V. La @tab-trazabilidad indica dónde está el resto.

== Factibilidad de una coalición

Es la única comprobación de la @eq-cobertura y la @eq-llegada en todo el sistema. La usan las estrategias, las tareas y la calculadora (`modelo/Factibilidad.java`).

#ejemplo[
```java
public static boolean cubre(Coalicion c, Foco t) {
    double[] suma = new double[Especialidad.K];
    for (AgenteConRol m : c.miembros()) {
        suma[m.rol().ordinal()] += m.aportacion();
    }
    for (Especialidad e : Especialidad.values()) {
        if (suma[e.ordinal()] < t.requisito(e)) {
            return false;
        }
    }
    return true;
}

public static double llegada(Coalicion c, Foco t, double tau) {
    double maximo = 0;
    for (AgenteConRol m : c.miembros()) {
        maximo = Math.max(maximo, m.unidad().tiempoViaje(t.loc()));
    }
    return tau + maximo;
}

public static boolean esFactible(Coalicion c, Foco t, double tau) {
    return cubre(c, t) && llegada(c, t, tau) <= t.dl();
}
```
]

== Búsqueda exhaustiva

El método recorre en profundidad un foco por nivel (`csg/Exhaustiva.java`). `opciones` contiene las coaliciones minimales de cada foco y `ocupadas`, las unidades ya asignadas.

#ejemplo[
```java
private void asignarDesde(int k, double valor, double llegada) {
    if (k == focos.size()) {
        if (mejora(valor, llegada)) {
            mejorValor = valor;
            mejorUnidades = ocupadas.cardinality();
            mejorLlegada = llegada;
            mejor = parcial.clone();
            progreso.mejora(valor, Double.POSITIVE_INFINITY);
        }
        return;
    }
    // Con índices: un iterador por llamada falsearía la medida de memoria.
    List<Opcion> deFoco = opciones.get(k);
    for (int i = 0; i < deFoco.size(); i++) {
        Opcion o = deFoco.get(i);
        // Una unidad no puede estar en dos coaliciones.
        if (!ocupadas.intersects(o.unidades())) {
            ocupadas.or(o.unidades());
            parcial[k] = o.coalicion();
            asignarDesde(k + 1, valor + focos.get(k).w(), llegada + o.llegada());
            ocupadas.andNot(o.unidades());
        }
    }
    // El foco también puede quedar sin atender, para reservar sus unidades a otros.
    parcial[k] = null;
    asignarDesde(k + 1, valor, llegada);
}
```
]

== Heurística voraz

Contract Net invoca esta misma estrategia con un solo foco (`csg/Voraz.java`).

#ejemplo[
```java
static final Comparator<Foco> ORDEN_FOCOS =
        Comparator.comparingDouble(Foco::w).reversed().thenComparing(Foco::id);

static Comparator<Coalicion> preferencia(Foco t) {
    // El instante actual no afecta al orden, así que se usa 0.
    return Comparator.<Coalicion>comparingInt(c -> c.miembros().size())
            .thenComparingDouble(c -> Factibilidad.llegada(c, t, 0));
}

public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
    List<Foco> focos = new ArrayList<>(minimales.keySet());
    focos.sort(ORDEN_FOCOS);
    Set<String> ocupadas = new HashSet<>();
    Map<Foco, Coalicion> asignacion = new LinkedHashMap<>();
    for (Foco t : focos) {
        minimales.get(t).stream()
                .filter(c -> c.miembros().stream().noneMatch(m -> ocupadas.contains(m.unidad().id())))
                .min(preferencia(t))
                .ifPresent(c -> {
                    asignacion.put(t, c);
                    for (AgenteConRol m : c.miembros()) {
                        ocupadas.add(m.unidad().id());
                    }
                });
    }
    return asignacion;
}
```
]

== Valor de Shapley exacto

Calcula la @eq-shapley sobre el juego interno de la coalición, con los subgrupos representados como máscaras de bits (`reparto/ShapleyExacto.java`).

#ejemplo[
```java
public Map<String, Double> repartir(Coalicion c, Foco t) {
    JuegoInterno juego = new JuegoInterno(c, t, focos, tau);
    int n = juego.jugadores();
    double[] valores = new double[1 << n];
    for (int s = 0; s < valores.length; s++) {
        valores[s] = juego.valor(s);
    }
    double[] pesos = pesos(n);
    double[] x = new double[n];
    for (int i = 0; i < n; i++) {
        int bit = 1 << i;
        for (int s = 0; s < valores.length; s++) {
            if ((s & bit) == 0) {
                x[i] += pesos[Integer.bitCount(s)] * (valores[s | bit] - valores[s]);
            }
        }
    }
    return juego.pagos(x);
}
```
]

== Detalles de implementación

*Ficheros de planes compartidos.* `contract_net.asl` contiene la negociación, `organizacion.asl` la creación de los grupos y la adopción de roles, `reparto.asl` el reparto del valor de una ronda, que usan `centro_coordinacion` y `lanzador`, `coaliciones.asl` las reglas que indican qué coaliciones siguen vigentes y qué unidades no están disponibles, y `mensajeria.asl` el envío de mensajes.

*Disolución de la coalición.* La realiza el plan `supervisar_coalicion`. Para declarar un vencimiento añade `vencido(S,A)` a la organización. Moise emite entonces una señal `oblUnfulfilled` por cada obligación de la norma `plazo` que seguía activa, y el agente la registra en la métrica `obligaciones_incumplidas`. Después destruye el esquema, porque hasta entonces Moise no permite que los miembros dejen sus roles, espera a que los dejen con el plan `abandonar_coalicion` y destruye el grupo. El `lanzador` no exporta las métricas hasta que se han disuelto todas las coaliciones.

*Cambios en cada instante.* Al pasar de $tau$ a $tau + 1$, la zona cierra primero los focos cuyo plazo ha vencido, después publica las unidades que se averían y disuelve sus coaliciones, mueve las demás unidades en camino y por último publica el nuevo instante. La posición de una unidad que salió en el instante $s$ se obtiene avanzando $floor(vel_i dot (tau - s))$ casillas desde su origen. Cuando no quedan focos activos ni por aparecer, las unidades dejan de invocar `avanzarTiempo` y el tiempo se detiene mientras se hacen los últimos repartos. Como los plazos son enteros, observar la llegada en el primer instante entero posterior no altera si se cumple la @eq-llegada.

*Sorteo de averías.* La avería se sortea al salir, con la probabilidad `fallos`. Si toca, se elige también al azar en cuál de los instantes del viaje ocurre, y la unidad se queda donde estaba en el instante anterior. Cada sorteo usa un generador propio, creado a partir de la semilla, la unidad y su número de viaje, de modo que el resultado no depende del orden en que salen las unidades.

*Disolución tras una avería.* La disolución la inicia la zona al avanzar el tiempo, antes de publicar el nuevo instante. Publica `averiada(I)` e invoca `anularAsignacion` en la tarea afectada, que vuelve a `pendiente` e invoca a su vez `liberarCoalicion`. Con ella, la zona cancela los viajes de los demás miembros y publica `coalicion_fallida(R, T, Averiadas)`. Las unidades se consideran libres desde ese momento, así que la ronda siguiente no espera a que los agentes disuelvan el grupo.

*Orden de publicación.* El orden en que se publican las propiedades de la @tab-observables forma parte del diseño. La zona retira `foco_activo(T)` o publica `coalicion_fallida(R, T, Averiadas)` antes de anunciar la ronda siguiente, para que ninguna unidad se considere ocupada con una coalición que ya ha concluido, y actualiza `focos_por_aparecer` después de publicar los focos nuevos, para que `lanzador` no dé por terminada la simulación antes de tiempo.

*Medición del cómputo.* Las primeras ejecuciones de un código en Java son mucho más lentas que las siguientes, porque todavía no se ha compilado, y en instancias pequeñas ese arranque ocultaría la diferencia entre algoritmos. Por eso cada cálculo se repite durante 100 ms, entre 5 y 1000 veces, se descarta la primera mitad de las medidas y se registra la mediana del resto. Si se alcanza un segundo no se repite más. El instante de cada solución intermedia y la memoria se toman en las mismas repeticiones y con la misma mediana.

La acción devuelve la asignación y el término `computo(Enumeracion, Perfil, Busqueda, Bytes)`, que el agente registra en el recolector. `Perfil` es la lista de soluciones encontradas, cada una con su instante, su valor y su cota. La última es la devuelta, y es la única en las estrategias que no tienen ninguna hasta terminar. Si la estrategia no calcula cota, se anota la suma de los valores de los focos atendibles.

*Óptimo de referencia.* La clase `Optimo` calcula el valor máximo de una ronda, sin devolver las coaliciones. Recorre los focos de mayor a menor valor y poda de dos formas: abandona una combinación si ni atendiendo todos los focos restantes superaría a la mejor, y no repite un foco con las mismas unidades ocupadas si ya llegó a él con igual o más valor. Renuncia tras explorar 2 millones de estados, un número y no un tiempo para que las rondas sin óptimo sean las mismas en cualquier máquina. Se calcula al terminar la simulación, para no interferir en los tiempos medidos.

*Existencia de un reparto estable.* El problema lineal de la @eq-pago-minimo, que determina si existe algún reparto estable, se resuelve con el método símplex revisado sobre su dual. El dual tiene una restricción por unidad, y no una por coalición, por lo que el tamaño de la matriz no depende del número de coaliciones, que puede ser muy grande.

*Atención no factible.* Si la coalición no fuera factible, `atender` devolvería el foco a pendiente, o a caducado si no queda plazo. No llega a ocurrir, porque solo se invoca con la coalición completa.

*Contenido de las pruebas.*

- *Pruebas unitarias* (JUnit 5) de la lógica Java: factibilidad y enumeración, estrategias, óptimo de referencia, medición del cómputo, repartos y estabilidad, generación del escenario, sorteo de averías, ciclo de vida de los focos, configuración y métricas. Varias usan como caso el ejemplo del Capítulo I, cuya solución se conoce.
- *Pruebas de agentes* (JaCaMo), que ejecutan los artefactos y las acciones internas desde agentes Jason: la elección de los participantes y del iniciador en Contract Net, la apertura de rondas, las reglas de la organización, la disolución de las coaliciones, las averías, la asignación y atención de focos, el reparto y la exportación de métricas.
