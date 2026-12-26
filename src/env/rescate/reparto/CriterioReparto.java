package rescate.reparto;

import java.util.Map;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/** Criterio de reparto del valor de un foco resuelto entre los miembros de su coalición. */
public interface CriterioReparto {

    /**
     * Reparte w_t entre los miembros de {@code c}, la coalición que ha resuelto {@code t}. Devuelve el
     * pago x_i de cada unidad, por id y en el orden de los miembros; los pagos suman w_t.
     */
    Map<String, Double> repartir(Coalicion c, Foco t);
}
