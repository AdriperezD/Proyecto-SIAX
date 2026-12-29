package rescate.csg;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import rescate.modelo.Coalicion;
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
     * Resuelve la ronda con {@code algoritmo}.
     *
     * @throws IllegalArgumentException si hay más de {@link #JUGADORES_MAXIMOS} jugadores
     */
    static Map<Foco, Coalicion> formar(Ronda ronda, AlgoritmoCSG algoritmo, EstrategiaCSG.Progreso progreso) {
        int unidades = ronda.unidades();
        int focos = ronda.focos.size();
        if (focos == 0) {
            return Map.of();
        }
        if (unidades + focos > JUGADORES_MAXIMOS) {
            throw new IllegalArgumentException("la ronda tiene " + unidades + " unidades candidatas y " + focos
                    + " focos atendibles, y se admiten " + JUGADORES_MAXIMOS + " en total como máximo");
        }
        double[] v = new double[1 << (unidades + focos)];
        Map<Integer, Ronda.Opcion> porMascara = new HashMap<>();
        double cota = 0;
        for (int k = 0; k < focos; k++) {
            double maximo = 0;
            for (Ronda.Opcion o : ronda.opciones.get(k)) {
                int mascara = 1 << (unidades + k) | (int) o.unidades();
                v[mascara] = o.valor();
                porMascara.put(mascara, o);
                maximo = Math.max(maximo, o.valor());
            }
            cota += maximo;
        }
        Ronda.Opcion[] elegidas = new Ronda.Opcion[focos];
        for (int mascara : algoritmo.resolver(v, cota, Ronda.sinDesempate(progreso))) {
            Ronda.Opcion o = porMascara.get(mascara);
            if (o != null) {
                elegidas[Integer.numberOfTrailingZeros(mascara >>> unidades)] = o;
            }
        }
        return ronda.asignacion(elegidas);
    }
}
