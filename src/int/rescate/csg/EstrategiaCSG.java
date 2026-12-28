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
     * Igual que {@link #formar(Map)}, pero ejecuta {@code primeraSolucion} una vez, en cuanto dispone de una solución
     * completa que podría devolver si se interrumpiera. Las estrategias que no tienen ninguna hasta terminar no la
     * ejecutan, que es lo que hace esta implementación.
     */
    default Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales, Runnable primeraSolucion) {
        return formar(minimales);
    }
}
