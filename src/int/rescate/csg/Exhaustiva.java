package rescate.csg;

import java.util.ArrayList;
import java.util.BitSet;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Enumeración exhaustiva: recorre todas las soluciones de la ronda formadas por coaliciones minimales y
 * devuelve la de mayor valor (eq-objetivo), que por la Propiedad 1 es un óptimo del problema completo. A
 * igualdad de valor se queda con la primera que encuentra. No descarta soluciones con cotas, porque es
 * la referencia sin optimizar de la comparación, así que su tiempo crece exponencialmente con el número
 * de unidades y de focos.
 */
public final class Exhaustiva implements EstrategiaCSG {

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        return new Busqueda(minimales).resolver();
    }

    /**
     * Una coalición y el conjunto de sus unidades, representadas por su índice. Se prepara una sola vez
     * para que el tiempo medido sea el de la enumeración y no el de comparar ids.
     */
    private record Opcion(Coalicion coalicion, BitSet unidades) {}

    /** Búsqueda en profundidad con un nivel por foco. */
    private static final class Busqueda {
        private final List<Foco> focos;
        private final List<List<Opcion>> opciones = new ArrayList<>();
        private final BitSet ocupadas = new BitSet();
        /** Coalición asignada a cada foco en la asignación parcial, o null si queda sin atender. */
        private final Coalicion[] parcial;
        private Coalicion[] mejor;
        private double mejorValor = -1;

        Busqueda(Map<Foco, List<Coalicion>> minimales) {
            focos = List.copyOf(minimales.keySet());
            parcial = new Coalicion[focos.size()];
            Map<String, Integer> indices = new HashMap<>();
            for (Foco t : focos) {
                List<Opcion> deFoco = new ArrayList<>();
                for (Coalicion c : minimales.get(t)) {
                    BitSet unidades = new BitSet();
                    for (AgenteConRol m : c.miembros()) {
                        unidades.set(indices.computeIfAbsent(m.unidad().id(), id -> indices.size()));
                    }
                    deFoco.add(new Opcion(c, unidades));
                }
                opciones.add(deFoco);
            }
        }

        Map<Foco, Coalicion> resolver() {
            asignarDesde(0, 0);
            Map<Foco, Coalicion> asignacion = new LinkedHashMap<>();
            for (int k = 0; k < mejor.length; k++) {
                if (mejor[k] != null) {
                    asignacion.put(focos.get(k), mejor[k]);
                }
            }
            return asignacion;
        }

        /** Prueba las opciones del foco k y los siguientes; {@code valor} es el de la asignación parcial. */
        private void asignarDesde(int k, double valor) {
            if (k == focos.size()) {
                if (valor > mejorValor) {
                    mejorValor = valor;
                    mejor = parcial.clone();
                }
                return;
            }
            for (Opcion o : opciones.get(k)) {
                // Una unidad no puede estar en dos coaliciones.
                if (!ocupadas.intersects(o.unidades())) {
                    ocupadas.or(o.unidades());
                    parcial[k] = o.coalicion();
                    asignarDesde(k + 1, valor + focos.get(k).w());
                    ocupadas.andNot(o.unidades());
                }
            }
            // El foco también puede quedar sin atender, para reservar sus unidades a otros.
            parcial[k] = null;
            asignarDesde(k + 1, valor);
        }
    }
}
