package rescate.csg;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Aplica un algoritmo de CSG sin modificar a cada foco por separado: los recorre en el mismo orden que {@link Voraz},
 * resuelve el juego de ese foco ({@link JuegoConjunto}), fija su coalición y sigue con las unidades que quedan libres.
 * El algoritmo es óptimo dentro de cada foco, pero la ronda puede no serlo, porque una coalición puede bloquear
 * combinaciones mejores. Todas las coaliciones de un foco valen w_t, así que con los desempates de {@link Voraz} obtiene
 * su misma asignación.
 */
public final class FocoAFoco implements EstrategiaCSG {

    private final JuegoConjunto.AlgoritmoCSG algoritmo;

    FocoAFoco(JuegoConjunto.AlgoritmoCSG algoritmo) {
        this.algoritmo = algoritmo;
    }

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        return formar(minimales, (valor, cota) -> { });
    }

    /** El progreso no recibe ninguna cota, porque las del algoritmo solo valen para el foco que está resolviendo. */
    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales, Progreso progreso) {
        List<Foco> focos = new ArrayList<>(minimales.keySet());
        focos.sort(Voraz.ORDEN_FOCOS);
        Set<String> ocupadas = new HashSet<>();
        Map<Foco, Coalicion> asignacion = new LinkedHashMap<>();
        double acumulado = 0;
        for (Foco t : focos) {
            List<Coalicion> disponibles = minimales.get(t).stream()
                    .filter(c -> c.miembros().stream().noneMatch(m -> ocupadas.contains(m.unidad().id())))
                    .sorted(Voraz.preferencia(t))
                    .toList();
            if (disponibles.isEmpty()) {
                continue;
            }
            double anteriores = acumulado;
            Coalicion elegida = JuegoConjunto.formar(new Ronda(t, disponibles), algoritmo,
                    (valor, cota) -> progreso.mejora(anteriores + valor, Double.POSITIVE_INFINITY)).get(t);
            asignacion.put(t, elegida);
            acumulado += t.w();
            for (AgenteConRol m : elegida.miembros()) {
                ocupadas.add(m.unidad().id());
            }
        }
        return asignacion;
    }
}
