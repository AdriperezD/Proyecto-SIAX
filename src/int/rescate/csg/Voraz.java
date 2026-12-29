package rescate.csg;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;

/**
 * Heurística voraz: recorre los focos de mayor a menor valor w_t y asigna a cada uno, entre sus
 * coaliciones formadas solo por unidades sin asignar, la de menos miembros y, a igualdad, la que antes
 * llega. No garantiza el óptimo, porque una elección puede bloquear combinaciones mejores.
 */
public final class Voraz implements EstrategiaCSG {

    /** Orden en que se recorren los focos: de mayor a menor valor. */
    static final Comparator<Foco> ORDEN_FOCOS =
            Comparator.comparingDouble(Foco::w).reversed().thenComparing(Foco::id);

    /** Preferencia entre las coaliciones de un foco: la de menos miembros y, a igualdad, la que antes llega. */
    static Comparator<Coalicion> preferencia(Foco t) {
        // El instante actual suma lo mismo a todas las llegadas, así que no afecta al orden.
        return Comparator.<Coalicion>comparingInt(c -> c.miembros().size())
                .thenComparingDouble(c -> Factibilidad.llegada(c, t, 0));
    }

    @Override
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
}
