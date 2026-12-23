package rescate.csg;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.SplittableRandom;
import java.util.random.RandomGenerator;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Asignación aleatoria, línea base de la comparación: recorre los focos en orden aleatorio y asigna a
 * cada uno una de sus coaliciones formadas solo por unidades sin asignar, todas con la misma
 * probabilidad. Un foco solo queda sin atender si no le queda ninguna. La misma semilla y la misma
 * entrada, en el mismo orden, dan siempre la misma asignación.
 */
public final class Aleatoria implements EstrategiaCSG {

    private final long semilla;

    public Aleatoria(long semilla) {
        this.semilla = semilla;
    }

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        // La zona genera unidades y focos con Random a partir de la misma semilla. Otro generador evita
        // repetir su secuencia, que correlacionaría las elecciones con el escenario.
        RandomGenerator azar = new SplittableRandom(semilla);
        List<Foco> focos = new ArrayList<>(minimales.keySet());
        Collections.shuffle(focos, azar);
        Set<String> ocupadas = new HashSet<>();
        Map<Foco, Coalicion> asignacion = new LinkedHashMap<>();
        for (Foco t : focos) {
            List<Coalicion> disponibles = minimales.get(t).stream()
                    .filter(c -> c.miembros().stream().noneMatch(m -> ocupadas.contains(m.unidad().id())))
                    .toList();
            if (disponibles.isEmpty()) {
                continue;
            }
            Coalicion elegida = disponibles.get(azar.nextInt(disponibles.size()));
            asignacion.put(t, elegida);
            for (AgenteConRol m : elegida.miembros()) {
                ocupadas.add(m.unidad().id());
            }
        }
        return asignacion;
    }
}
