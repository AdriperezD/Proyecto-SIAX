package rescate.modelo;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.OptionalDouble;

/**
 * Valor óptimo de una ronda (eq-objetivo), la referencia con la que se mide la calidad de todas las estrategias.
 * No es una estrategia más: solo calcula el valor, no las coaliciones, y no se mide su tiempo. Por eso, a diferencia
 * de la enumeración exhaustiva, puede descartar soluciones y resolver rondas que aquella no terminaría.
 */
public final class Optimo {

    /**
     * Situaciones distintas que se exploran como máximo antes de renunciar. Es un número y no un tiempo para que las
     * rondas sin óptimo sean siempre las mismas, sea cual sea la máquina. También limita la memoria.
     */
    static final int ESTADOS_MAXIMOS = 2_000_000;

    /** Focos con alguna coalición, de mayor a menor valor, y conjuntos de unidades que pueden atender cada uno. */
    private final List<Foco> focos;
    private final List<long[]> opciones = new ArrayList<>();
    /** Suma de los valores de los focos k y siguientes: lo máximo que pueden añadir. */
    private final double[] restante;
    /** Por foco k, el mayor valor con el que se ha llegado a él con cada conjunto de unidades ocupadas. */
    private final List<Map<Long, Double>> visitados = new ArrayList<>();
    private final int estadosMaximos;
    private int estados;
    private double mejor;

    private Optimo(Map<Foco, List<Coalicion>> minimales, Map<String, Integer> indices, int estadosMaximos) {
        this.estadosMaximos = estadosMaximos;
        focos = minimales.keySet().stream().filter(t -> !minimales.get(t).isEmpty())
                .sorted(Comparator.comparingDouble(Foco::w).reversed().thenComparing(Foco::id)).toList();
        restante = new double[focos.size() + 1];
        for (int k = focos.size() - 1; k >= 0; k--) {
            restante[k] = restante[k + 1] + focos.get(k).w();
        }
        for (Foco t : focos) {
            opciones.add(conjuntos(minimales.get(t), indices));
            visitados.add(new HashMap<>());
        }
    }

    /**
     * Mayor valor que se puede obtener en una ronda a partir de las coaliciones minimales de cada foco (Propiedad 1).
     * Está vacío si calcularlo exige explorar demasiadas situaciones o si intervienen más de 64 unidades.
     */
    public static OptionalDouble valor(Map<Foco, List<Coalicion>> minimales) {
        return valor(minimales, ESTADOS_MAXIMOS);
    }

    static OptionalDouble valor(Map<Foco, List<Coalicion>> minimales, int estadosMaximos) {
        Map<String, Integer> indices = new HashMap<>();
        minimales.values().forEach(coaliciones -> coaliciones.forEach(c -> c.miembros()
                .forEach(m -> indices.putIfAbsent(m.unidad().id(), indices.size()))));
        if (indices.size() > Long.SIZE) {
            return OptionalDouble.empty();
        }
        Optimo busqueda = new Optimo(minimales, indices, estadosMaximos);
        busqueda.explorar(0, 0, 0);
        return busqueda.estados > estadosMaximos ? OptionalDouble.empty() : OptionalDouble.of(busqueda.mejor);
    }

    /**
     * Unidades de cada coalición, como máscaras de bits. Se omiten las que contienen a otra: atienden el mismo foco
     * y dejan menos unidades libres, así que no pueden mejorar el valor.
     */
    private static long[] conjuntos(List<Coalicion> coaliciones, Map<String, Integer> indices) {
        long[] ordenados = coaliciones.stream()
                .map(c -> c.miembros().stream().mapToLong(m -> 1L << indices.get(m.unidad().id())).sum())
                .distinct().sorted(Comparator.comparingInt(Long::bitCount)).mapToLong(Long::longValue).toArray();
        List<Long> necesarios = new ArrayList<>();
        for (long conjunto : ordenados) {
            if (necesarios.stream().noneMatch(menor -> (menor & ~conjunto) == 0)) {
                necesarios.add(conjunto);
            }
        }
        return necesarios.stream().mapToLong(Long::longValue).toArray();
    }

    /** Prueba las opciones del foco k y los siguientes con las unidades {@code ocupadas} y {@code valor} ya obtenido. */
    private void explorar(int k, long ocupadas, double valor) {
        mejor = Math.max(mejor, valor);
        if (!puedeMejorar(k, valor)) {
            return;
        }
        Double anterior = visitados.get(k).get(ocupadas);
        if (anterior != null && anterior >= valor) {
            return;
        }
        visitados.get(k).put(ocupadas, valor);
        estados++;
        for (long conjunto : opciones.get(k)) {
            if ((conjunto & ocupadas) == 0) {
                explorar(k + 1, ocupadas | conjunto, valor + focos.get(k).w());
                if (!puedeMejorar(k, valor)) {
                    return;
                }
            }
        }
        explorar(k + 1, ocupadas, valor);
    }

    private boolean puedeMejorar(int k, double valor) {
        return estados <= estadosMaximos && valor + restante[k] > mejor;
    }
}
