package rescate.reparto;

import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Estabilidad del reparto de una ronda completa.
 *
 * @param enNucleo              si el reparto pertenece al núcleo (eq-core)
 * @param unidadesConIncentivo  unidades que pertenecen a algún grupo bloqueante de los comprobados
 * @param incentivoMaximo       mayor v^r(S) - x(S) de los grupos comprobados, o 0 si ninguno bloquea
 */
public record Estabilidad(boolean enNucleo, int unidadesConIncentivo, double incentivoMaximo) {

    /** Margen para que el redondeo de los pagos no se confunda con un incentivo. */
    private static final double TOLERANCIA = 1e-9;

    /**
     * Comprueba el núcleo recorriendo solo las coaliciones minimales factibles de la ronda (Propiedad 2).
     * Esa propiedad supone pagos no negativos, y el valor de Shapley puede no cumplirlo. Por eso se
     * comprueban también las unidades con pago negativo, que se bloquean solas porque v^r({i}) >= 0.
     *
     * @param minimales coaliciones minimales de cada foco pendiente, con todas las unidades libres
     * @param pagos     pagos de todas las coaliciones de la ronda, por id; quien no aparece recibe 0
     */
    public static Estabilidad comprobar(Map<Foco, List<Coalicion>> minimales, Map<String, Double> pagos) {
        Set<String> conIncentivo = new HashSet<>();
        double maximo = 0;
        for (Map.Entry<Foco, List<Coalicion>> entrada : minimales.entrySet()) {
            for (Coalicion c : entrada.getValue()) {
                double incentivo = entrada.getKey().w();
                for (AgenteConRol m : c.miembros()) {
                    incentivo -= pagos.getOrDefault(m.unidad().id(), 0.0);
                }
                if (incentivo > TOLERANCIA) {
                    maximo = Math.max(maximo, incentivo);
                    for (AgenteConRol m : c.miembros()) {
                        conIncentivo.add(m.unidad().id());
                    }
                }
            }
        }
        for (Map.Entry<String, Double> pago : pagos.entrySet()) {
            if (pago.getValue() < -TOLERANCIA) {
                maximo = Math.max(maximo, -pago.getValue());
                conIncentivo.add(pago.getKey());
            }
        }
        return new Estabilidad(conIncentivo.isEmpty(), conIncentivo.size(), maximo);
    }

    /**
     * Estabilidad interna (eq-nucleo-interno): indica si ningún subgrupo propio de la coalición {@code c}, que
     * atiende {@code t}, ganaría más por su cuenta. A diferencia del núcleo, no tiene en cuenta a las unidades
     * de fuera de la coalición. {@code focos} son los focos pendientes de la ronda, abierta en {@code tau}.
     */
    public static boolean enNucleoInterno(Coalicion c, Foco t, List<Foco> focos, double tau, Map<String, Double> pagos) {
        return new JuegoInterno(c, t, focos, tau).enNucleo(pagos, TOLERANCIA);
    }
}
