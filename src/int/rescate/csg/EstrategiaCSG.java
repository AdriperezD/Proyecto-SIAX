package rescate.csg;

import java.util.List;
import java.util.Map;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/** Interfaz común de los algoritmos de generación de estructuras de coaliciones. */
public interface EstrategiaCSG {

    /**
     * Elige la coalición que atiende cada foco, sin que una unidad aparezca en dos coaliciones.
     *
     * @param minimales coaliciones minimales factibles de cada foco pendiente, las únicas que hay que
     *                  considerar (Propiedad 1)
     * @return la coalición asignada a cada foco (eq-asignacion). Los focos ausentes quedan sin atender y
     *         las unidades ausentes forman coaliciones unitarias sin foco
     */
    Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales);

    /**
     * Igual que {@link #formar(Map)}, pero avisa a {@code progreso} de cada solución intermedia. Las estrategias que no
     * tienen ninguna hasta terminar no avisan, que es lo que hace esta implementación.
     */
    default Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales, Progreso progreso) {
        return formar(minimales);
    }

    /** Recibe las soluciones completas que una estrategia va encontrando y que podría devolver si se interrumpiera. */
    @FunctionalInterface
    interface Progreso {

        /**
         * @param valor suma de los valores de los focos atendidos, nunca menor que la de la solución anterior
         * @param cota  valor que ninguna solución puede superar, según lo explorado hasta ahora, o infinito si la
         *              estrategia no calcula ninguno
         */
        void mejora(double valor, double cota);
    }
}
