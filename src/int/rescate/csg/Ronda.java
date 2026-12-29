package rescate.csg;

import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;

/**
 * Datos de una ronda preparados para IDP, IP y sus variantes: los focos que tienen alguna coalición minimal y, para cada
 * uno, sus opciones, con las unidades como máscaras de bits y un valor v(C, t) que ya incluye el desempate. El desempate
 * resta en total menos que 1 a cada solución. Como los valores w_t son enteros, solo decide entre soluciones de igual
 * valor.
 */
final class Ronda {

    /** Coalición que puede atender un foco, máscara de sus unidades y valor v(C, t) con el desempate restado. */
    record Opcion(Coalicion coalicion, long unidades, double valor) {}

    final List<Foco> focos = new ArrayList<>();
    /** Opciones de cada foco, sin repetir conjuntos de unidades. */
    final List<List<Opcion>> opciones = new ArrayList<>();
    private final Map<String, Integer> indices = new HashMap<>();

    /**
     * Ronda completa. El desempate es el de {@link Exhaustiva}: menos unidades y, después, menor suma de llegadas.
     *
     * @throws IllegalArgumentException si algún foco tiene un valor no entero o hay más de 64 unidades
     */
    Ronda(Map<Foco, List<Coalicion>> minimales) {
        minimales.forEach((t, coaliciones) -> {
            if (!coaliciones.isEmpty()) {
                focos.add(t);
                indexar(coaliciones);
            }
        });
        double sumaLlegadas = 0;
        for (Foco t : focos) {
            sumaLlegadas += minimales.get(t).stream().mapToDouble(c -> Factibilidad.llegada(c, t, 0)).max().orElseThrow();
        }
        for (Foco t : focos) {
            double[] desempates = new double[minimales.get(t).size()];
            for (int i = 0; i < desempates.length; i++) {
                // Las llegadas de una solución suman menos que una unidad, y todo junto, menos que unidades + 1.
                Coalicion c = minimales.get(t).get(i);
                desempates[i] = (c.miembros().size() + Factibilidad.llegada(c, t, 0) / (sumaLlegadas + 1)) / (unidades() + 1);
            }
            opciones.add(crearOpciones(t, minimales.get(t), desempates));
        }
    }

    /** Ronda con un solo foco, cuyas coaliciones, al menos una, se prefieren en el orden en que se dan. */
    Ronda(Foco t, List<Coalicion> porPreferencia) {
        focos.add(t);
        indexar(porPreferencia);
        double[] desempates = new double[porPreferencia.size()];
        for (int i = 0; i < desempates.length; i++) {
            desempates[i] = (double) i / desempates.length;
        }
        opciones.add(crearOpciones(t, porPreferencia, desempates));
    }

    private void indexar(Collection<Coalicion> coaliciones) {
        for (Coalicion c : coaliciones) {
            for (AgenteConRol m : c.miembros()) {
                indices.putIfAbsent(m.unidad().id(), indices.size());
            }
        }
        if (indices.size() > Long.SIZE) {
            throw new IllegalArgumentException("hay más de " + Long.SIZE + " unidades candidatas: " + indices.size());
        }
    }

    private List<Opcion> crearOpciones(Foco t, List<Coalicion> coaliciones, double[] desempates) {
        if (t.w() != Math.rint(t.w())) {
            throw new IllegalArgumentException(t.id() + ": el valor debe ser entero: " + t.w());
        }
        List<Opcion> deFoco = new ArrayList<>();
        Set<Long> vistas = new HashSet<>();
        for (int i = 0; i < desempates.length; i++) {
            long mascara = 0;
            for (AgenteConRol m : coaliciones.get(i).miembros()) {
                mascara |= 1L << indices.get(m.unidad().id());
            }
            // Las mismas unidades con otros roles no aportan nada distinto: se conserva la primera coalición.
            if (vistas.add(mascara)) {
                deFoco.add(new Opcion(coaliciones.get(i), mascara, t.w() - desempates[i]));
            }
        }
        return deFoco;
    }

    /** Número de unidades que aparecen en alguna coalición. */
    int unidades() {
        return indices.size();
    }

    /** Asignación con la opción elegida para cada foco, o null si queda sin atender. */
    Map<Foco, Coalicion> asignacion(Opcion[] elegidas) {
        Map<Foco, Coalicion> asignacion = new LinkedHashMap<>();
        for (int k = 0; k < elegidas.length; k++) {
            if (elegidas[k] != null) {
                asignacion.put(focos.get(k), elegidas[k].coalicion());
            }
        }
        return asignacion;
    }

    /**
     * Progreso que recibe valores con el desempate restado y comunica a {@code destino} los de los focos. Basta con
     * redondear hacia arriba. La cota redondeada sigue siéndolo, porque redondear conserva el orden.
     */
    static EstrategiaCSG.Progreso sinDesempate(EstrategiaCSG.Progreso destino) {
        return (valor, cota) -> destino.mejora(Math.ceil(valor), Math.ceil(cota));
    }
}
