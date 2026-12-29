package rescate.csg;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * IP <em>anytime</em> (Rahwan et al., 2009), aplicado a la ronda completa ({@link JuegoConjunto}). Agrupa las
 * estructuras en subespacios según los tamaños de sus coaliciones, acota el valor de cada uno y los explora de mayor a menor cota,
 * hasta que ninguno puede mejorar la mejor estructura encontrada, que está disponible en todo momento.
 */
public final class IpAnytime implements EstrategiaCSG {

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        return formar(minimales, (valor, cota) -> { });
    }

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales, Progreso progreso) {
        return JuegoConjunto.formar(new Ronda(minimales), IpAnytime::resolver, progreso);
    }

    /** Estructura de coaliciones de valor máximo; los argumentos son los de {@link JuegoConjunto.AlgoritmoCSG}. */
    static List<Integer> resolver(double[] v, double cota, Progreso progreso) {
        return new Busqueda(v, cota, progreso).resolver();
    }

    /** Tamaños de las coaliciones de un subespacio, de mayor a menor, y cota superior de su valor. */
    private record Subespacio(int[] tamanos, double cota) {}

    private static final class Busqueda {
        private final double[] v;
        private final Progreso progreso;
        /** Cota superior del valor de las estructuras que quedan por explorar. */
        private double cota;
        /** Coalición con todos los jugadores. */
        private final int todos;
        /** Mayor valor de las coaliciones de cada tamaño. */
        private final double[] maximo;
        private List<Integer> mejor;
        private double mejorValor;

        Busqueda(double[] v, double cota, Progreso progreso) {
            this.v = v;
            this.cota = cota;
            this.progreso = progreso;
            todos = v.length - 1;
            maximo = new double[Integer.bitCount(todos) + 1];
            mejor = List.of(todos);
        }

        List<Integer> resolver() {
            examinarValores();
            if (mejorValor < cota) {
                List<Subespacio> subespacios = new ArrayList<>();
                int n = maximo.length - 1;
                generarSubespacios(n, n, new ArrayList<>(), subespacios);
                subespacios.sort(Comparator.comparingDouble(Subespacio::cota).reversed());
                for (Subespacio s : subespacios) {
                    if (terminado(s.cota())) {
                        break;
                    }
                    // Están ordenados, así que ninguno de los que quedan tiene una cota mayor.
                    cota = Math.min(cota, s.cota());
                    explorar(s.tamanos(), 0, todos, 0, s.cota(), new int[s.tamanos().length]);
                }
            }
            return mejor;
        }

        /** Recorre los valores una vez: obtiene los máximos y evalúa las estructuras de una y de dos coaliciones. */
        private void examinarValores() {
            for (int c = 1; c <= todos; c++) {
                int s = Integer.bitCount(c);
                maximo[s] = Math.max(maximo[s], v[c]);
                // Cada pareja se evalúa una vez, con la mitad mayor; la de todos los jugadores es la vacía.
                if (c > (todos ^ c)) {
                    double valor = v[c] + v[todos ^ c];
                    if (valor > mejorValor) {
                        guardar(valor, c == todos ? List.of(c) : List.of(c, todos ^ c));
                    }
                }
            }
        }

        /** Un subespacio por cada forma de sumar n con al menos tres tamaños: los demás ya se han evaluado. */
        private void generarSubespacios(int faltan, int mayor, List<Integer> tamanos, List<Subespacio> subespacios) {
            if (faltan == 0) {
                if (tamanos.size() > 2) {
                    subespacios.add(new Subespacio(tamanos.stream().mapToInt(Integer::intValue).toArray(),
                            tamanos.stream().mapToDouble(s -> maximo[s]).sum()));
                }
                return;
            }
            for (int s = Math.min(faltan, mayor); s > 0; s--) {
                tamanos.add(s);
                generarSubespacios(faltan - s, s, tamanos, subespacios);
                tamanos.remove(tamanos.size() - 1);
            }
        }

        /**
         * Ramificación y poda: prueba las coaliciones k y siguientes con los jugadores {@code libres}. {@code valor} es
         * el de las ya elegidas y {@code cotaRama}, lo máximo que puede alcanzar la estructura completa.
         */
        private void explorar(int[] tamanos, int k, int libres, double valor, double cotaRama, int[] elegidas) {
            if (k == tamanos.length) {
                if (valor > mejorValor) {
                    List<Integer> estructura = new ArrayList<>();
                    for (int c : elegidas) {
                        estructura.add(c);
                    }
                    guardar(valor, estructura);
                }
                return;
            }
            for (int c = libres; c != 0 && !terminado(cotaRama); c = (c - 1) & libres) {
                if (Integer.bitCount(c) != tamanos[k]) {
                    continue;
                }
                // Las coaliciones del mismo tamaño se eligen en orden decreciente para no repetir estructuras.
                if (k > 0 && tamanos[k] == tamanos[k - 1] && c > elegidas[k - 1]) {
                    continue;
                }
                double cotaConC = cotaRama - maximo[tamanos[k]] + v[c];
                if (cotaConC > mejorValor) {
                    elegidas[k] = c;
                    explorar(tamanos, k + 1, libres ^ c, valor + v[c], cotaConC, elegidas);
                }
            }
        }

        /** Indica si lo que tiene esta cota ya no puede mejorar la mejor estructura. */
        private boolean terminado(double cotaParcial) {
            return Math.min(cotaParcial, cota) <= mejorValor;
        }

        private void guardar(double valor, List<Integer> estructura) {
            mejorValor = valor;
            mejor = estructura;
            progreso.mejora(valor, cota);
        }
    }
}
