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

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        List<Foco> focos = new ArrayList<>(minimales.keySet());
        focos.sort(Comparator.comparingDouble(Foco::w).reversed().thenComparing(Foco::id));
        Set<String> ocupadas = new HashSet<>();
        Map<Foco, Coalicion> asignacion = new LinkedHashMap<>();
        for (Foco t : focos) {
            // El instante actual suma lo mismo a todas las llegadas, así que no afecta al orden.
            minimales.get(t).stream()
                    .filter(c -> c.miembros().stream().noneMatch(m -> ocupadas.contains(m.unidad().id())))
                    .min(Comparator.<Coalicion>comparingInt(c -> c.miembros().size())
                            .thenComparingDouble(c -> Factibilidad.llegada(c, t, 0)))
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
