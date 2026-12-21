package rescate.modelo;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

/**
 * Coalición (eq-coalicion): conjunto no vacío de agentes con rol en el que cada unidad aparece una
 * sola vez. Los miembros se guardan ordenados por id de unidad, de modo que la igualdad no depende
 * del orden en que se den y el recorrido es el mismo en todas las ejecuciones.
 */
public record Coalicion(List<AgenteConRol> miembros) {

    public Coalicion {
        if (miembros.isEmpty()) {
            throw new IllegalArgumentException("la coalición no puede estar vacía");
        }
        List<AgenteConRol> ordenados = new ArrayList<>(miembros);
        ordenados.sort(Comparator.comparing(m -> m.unidad().id()));
        for (int i = 1; i < ordenados.size(); i++) {
            String id = ordenados.get(i).unidad().id();
            if (id.equals(ordenados.get(i - 1).unidad().id())) {
                throw new IllegalArgumentException("la unidad " + id + " aparece más de una vez");
            }
        }
        miembros = List.copyOf(ordenados);
    }
}
