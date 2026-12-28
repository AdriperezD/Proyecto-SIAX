package rescate.csg;

import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;

/**
 * Expresa una ronda, en la que el valor de una coalición depende también del foco, v(C, t), como un juego con un solo
 * valor por coalición, v(C). Así se le puede aplicar un algoritmo de CSG puro sin modificarlo.
 *
 * <p>Los jugadores son las unidades que aparecen en alguna coalición minimal y los focos que tienen alguna. Solo vale
 * más que 0 la unión de un único foco con una de sus coaliciones minimales, así que cada estructura representa una
 * asignación (eq-asignacion): ninguna unidad ni ningún foco puede estar en dos coaliciones. Por la Propiedad 1, la
 * estructura de valor máximo es un óptimo de la ronda (eq-objetivo).
 */
final class JuegoConjunto {

    /** Tamaño máximo del juego, entre unidades y focos. Su tabla de valores ocupa 512 MiB. */
    static final int JUGADORES_MAXIMOS = 26;

    /** Algoritmo que encuentra una estructura de coaliciones de valor máximo. */
    @FunctionalInterface
    interface AlgoritmoCSG {

        /**
         * @param v        valor de cada coalición, no negativo. Su índice es una máscara con un bit por jugador, así
         *                 que hay 2^n valores; el de la coalición vacía es 0
         * @param cota     valor que ninguna estructura puede superar
         * @param progreso recibe cada estructura que mejora la anterior, desde la primera con valor positivo. Los
         *                 algoritmos que no tienen ninguna hasta terminar no avisan
         * @return las coaliciones de la estructura, como máscaras
         */
        List<Integer> resolver(double[] v, double cota, EstrategiaCSG.Progreso progreso);
    }

    private JuegoConjunto() {
    }

    /**
     * Resuelve la ronda con {@code algoritmo}. A igualdad de valor prefiere, como {@link Exhaustiva}, la solución que
     * ocupa menos unidades y, después, la de menor suma de tiempos de llegada.
     *
     * @throws IllegalArgumentException si hay más de {@link #JUGADORES_MAXIMOS} jugadores o algún foco tiene un valor
     *                                  no entero, con el que el desempate podría alterar el óptimo
     */
    static Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales, AlgoritmoCSG algoritmo,
            EstrategiaCSG.Progreso progreso) {
        List<Foco> focos = minimales.keySet().stream().filter(t -> !minimales.get(t).isEmpty()).toList();
        if (focos.isEmpty()) {
            return Map.of();
        }
        Map<String, Integer> indices = new HashMap<>();
        double sumaLlegadas = 0;
        for (Foco t : focos) {
            if (t.w() != Math.rint(t.w())) {
                throw new IllegalArgumentException(t.id() + ": el valor debe ser entero: " + t.w());
            }
            double ultima = 0;
            for (Coalicion c : minimales.get(t)) {
                for (AgenteConRol m : c.miembros()) {
                    indices.putIfAbsent(m.unidad().id(), indices.size());
                }
                ultima = Math.max(ultima, Factibilidad.llegada(c, t, 0));
            }
            sumaLlegadas += ultima;
        }
        int unidades = indices.size();
        if (unidades + focos.size() > JUGADORES_MAXIMOS) {
            throw new IllegalArgumentException("la ronda tiene " + unidades + " unidades candidatas y " + focos.size()
                    + " focos atendibles, y se admiten " + JUGADORES_MAXIMOS + " en total como máximo");
        }

        double[] v = new double[1 << (unidades + focos.size())];
        Map<Integer, Coalicion> porMascara = new HashMap<>();
        double cota = 0;
        for (int k = 0; k < focos.size(); k++) {
            Foco t = focos.get(k);
            double maximo = 0;
            for (Coalicion c : minimales.get(t)) {
                int mascara = 1 << (unidades + k);
                for (AgenteConRol m : c.miembros()) {
                    mascara |= 1 << indices.get(m.unidad().id());
                }
                // Las llegadas de una solución restan en total menos que una unidad, y ambas cosas juntas, menos
                // que 1, la diferencia mínima entre dos valores enteros: solo deciden los empates.
                double desempate = c.miembros().size() + Factibilidad.llegada(c, t, 0) / (sumaLlegadas + 1);
                double valor = t.w() - desempate / (JUGADORES_MAXIMOS + 1);
                // Las mismas unidades con otros roles valen lo mismo: se conserva la primera coalición.
                if (porMascara.putIfAbsent(mascara, c) == null) {
                    v[mascara] = valor;
                    maximo = Math.max(maximo, valor);
                }
            }
            cota += maximo;
        }

        // El desempate resta menos que 1 a cada solución, así que al redondear hacia arriba se recupera su valor
        // entero. La cota redondeada sigue siéndolo, porque redondear conserva el orden.
        EstrategiaCSG.Progreso sinDesempate = (valor, c) -> progreso.mejora(Math.ceil(valor), Math.ceil(c));
        Coalicion[] elegidas = new Coalicion[focos.size()];
        for (int mascara : algoritmo.resolver(v, cota, sinDesempate)) {
            Coalicion c = porMascara.get(mascara);
            if (c != null) {
                elegidas[Integer.numberOfTrailingZeros(mascara >>> unidades)] = c;
            }
        }
        Map<Foco, Coalicion> asignacion = new LinkedHashMap<>();
        for (int k = 0; k < elegidas.length; k++) {
            if (elegidas[k] != null) {
                asignacion.put(focos.get(k), elegidas[k]);
            }
        }
        return asignacion;
    }
}
