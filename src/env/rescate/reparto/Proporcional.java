package rescate.reparto;

import java.util.LinkedHashMap;
import java.util.Map;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Reparto proporcional a la contribución (eq-proporcional): cada miembro recibe según la parte del
 * requisito de su rol que cubre.
 */
public final class Proporcional implements CriterioReparto {

    @Override
    public Map<String, Double> repartir(Coalicion c, Foco t) {
        double total = 0;
        for (AgenteConRol m : c.miembros()) {
            total += contribucion(m, t);
        }
        Map<String, Double> pagos = new LinkedHashMap<>();
        for (AgenteConRol m : c.miembros()) {
            pagos.put(m.unidad().id(), t.w() * contribucion(m, t) / total);
        }
        return pagos;
    }

    /** Contribución a_i = min(cap_(i,e), req_(t,e)) / req_(t,e), con e el rol del miembro. */
    private static double contribucion(AgenteConRol m, Foco t) {
        double requisito = t.requisito(m.rol());
        if (requisito == 0) {
            throw new IllegalArgumentException(t.id() + " no requiere el rol de " + m.unidad().id());
        }
        return Math.min(m.aportacion(), requisito) / requisito;
    }
}
