#import "../plantilla.typ": *

= Código fuente relevante <anexo-codigo>

#show raw.where(block: true): set text(size: 8.5pt)

Este anexo recoge los fragmentos en los que se apoyan los resultados: la comprobación de factibilidad, dos de las estrategias y el cálculo del valor de Shapley. Se omiten los comentarios que repiten lo explicado en el Capítulo V. La @tab-trazabilidad indica dónde está el resto.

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
