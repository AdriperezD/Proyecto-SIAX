package rescate.csg;

import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Enumeración exhaustiva: recorre todas las soluciones de la ronda formadas por coaliciones minimales y
 * devuelve la de mayor valor (eq-objetivo), que por la Propiedad 1 es un óptimo del problema completo. A
 * igualdad de valor se queda con la primera que encuentra. No descarta soluciones con cotas, porque es
 * la referencia sin optimizar de la comparación, así que su tiempo crece exponencialmente con el número
 * de focos.
 */
public final class Exhaustiva implements EstrategiaCSG {

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        Busqueda busqueda = new Busqueda(minimales);
        busqueda.decidirDesde(0, 0);
        return busqueda.mejor;
    }

    /** Búsqueda en profundidad que decide los focos uno a uno. */
    private static final class Busqueda {
        private final Map<Foco, List<Coalicion>> minimales;
        private final List<Foco> focos;
        private final Set<String> ocupadas = new HashSet<>();
        private final Map<Foco, Coalicion> parcial = new LinkedHashMap<>();
        private Map<Foco, Coalicion> mejor = Map.of();
        private double mejorValor = 0;

        Busqueda(Map<Foco, List<Coalicion>> minimales) {
            this.minimales = minimales;
            this.focos = List.copyOf(minimales.keySet());
        }

        /** Prueba todas las opciones del foco k y los siguientes; {@code valor} es el de los ya decididos. */
        void decidirDesde(int k, double valor) {
            if (k == focos.size()) {
                if (valor > mejorValor) {
                    mejorValor = valor;
                    mejor = new LinkedHashMap<>(parcial);
                }
                return;
            }
            Foco t = focos.get(k);
            for (Coalicion c : minimales.get(t)) {
                List<String> ids = c.miembros().stream().map(m -> m.unidad().id()).toList();
                // Una unidad no puede estar en dos coaliciones.
                if (ids.stream().anyMatch(ocupadas::contains)) {
                    continue;
                }
                ocupadas.addAll(ids);
                parcial.put(t, c);
                decidirDesde(k + 1, valor + t.w());
                parcial.remove(t);
                ids.forEach(ocupadas::remove);
            }
            // El foco también puede quedar sin atender, para reservar sus unidades a otros.
            decidirDesde(k + 1, valor);
        }
    }
}
