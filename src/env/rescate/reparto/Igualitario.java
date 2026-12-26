package rescate.reparto;

import java.util.LinkedHashMap;
import java.util.Map;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/** Reparto igualitario: todos los miembros reciben w_t / |C|. */
public final class Igualitario implements CriterioReparto {

    @Override
    public Map<String, Double> repartir(Coalicion c, Foco t) {
        Map<String, Double> pagos = new LinkedHashMap<>();
        for (AgenteConRol m : c.miembros()) {
            pagos.put(m.unidad().id(), t.w() / c.miembros().size());
        }
        return pagos;
    }
}
