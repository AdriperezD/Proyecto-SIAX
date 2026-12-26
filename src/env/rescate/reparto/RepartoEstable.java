package rescate.reparto;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Cálculo del menor pago total con el que ningún grupo se desviaría: minimiza la suma de x_i sujeto a
 * x(C) >= w_t para cada coalición minimal factible C de cada foco t y a x_i >= 0 (eq-core y Propiedad 2).
 *
 * <p>Una solución de valor V tiene algún reparto en el núcleo si y solo si ese mínimo es V. No puede ser
 * menor, porque cada coalición formada exige su w_t; y si es V, cada una recibe exactamente su w_t.
 */
public final class RepartoEstable {

    private static final double TOLERANCIA = 1e-9;

    /** Coalición minimal: posiciones de sus unidades y valor del foco. */
    private record Restriccion(int[] unidades, double w) {
    }

    private RepartoEstable() {
    }

    /**
     * Mínimo pago total estable. Aplica el método símplex revisado al problema dual, que da un peso a cada
     * coalición sin que los de una misma unidad sumen más de 1. Así basta una matriz del tamaño del número
     * de unidades, aunque haya muchas coaliciones. Los pagos x son los precios de la base actual.
     */
    public static double minimoPagoTotal(Map<Foco, List<Coalicion>> minimales) {
        Map<String, Integer> posiciones = new LinkedHashMap<>();
        List<Restriccion> restricciones = new ArrayList<>();
        minimales.forEach((t, coaliciones) -> {
            for (Coalicion c : coaliciones) {
                int[] unidades = new int[c.miembros().size()];
                for (int k = 0; k < unidades.length; k++) {
                    AgenteConRol m = c.miembros().get(k);
                    unidades[k] = posiciones.computeIfAbsent(m.unidad().id(), id -> posiciones.size());
                }
                restricciones.add(new Restriccion(unidades, t.w()));
            }
        });

        // Las variables 0..n-1 son las holguras de las unidades, y n+j es el peso de la restricción j.
        int n = posiciones.size();
        double[][] inversa = new double[n][n];
        double[] valores = new double[n];
        int[] base = new int[n];
        for (int i = 0; i < n; i++) {
            inversa[i][i] = 1;
            valores[i] = 1;
            base[i] = i;
        }
        double[] x = new double[n];
        while (true) {
            // Regla de Bland: entra la primera variable que mejora y, en los empates, sale la primera. Evita ciclos.
            int entra = primeraQueMejora(restricciones, x);
            if (entra < 0) {
                double total = 0;
                for (double pago : x) {
                    total += pago;
                }
                return total;
            }
            int[] columna = entra < n ? new int[] {entra} : restricciones.get(entra - n).unidades();
            double mejora = mejora(columna, entra < n ? 0 : restricciones.get(entra - n).w(), x);
            double[] direccion = new double[n];
            int sale = -1;
            for (int i = 0; i < n; i++) {
                for (int u : columna) {
                    direccion[i] += inversa[i][u];
                }
                if (direccion[i] > TOLERANCIA) {
                    double diferencia = sale < 0 ? -1 : valores[i] / direccion[i] - valores[sale] / direccion[sale];
                    if (diferencia < -TOLERANCIA || (diferencia <= TOLERANCIA && base[i] < base[sale])) {
                        sale = i;
                    }
                }
            }
            pivotar(inversa, valores, direccion, sale);
            base[sale] = entra;
            for (int u = 0; u < n; u++) {
                x[u] += mejora * inversa[sale][u];
            }
        }
    }

    private static int primeraQueMejora(List<Restriccion> restricciones, double[] x) {
        for (int i = 0; i < x.length; i++) {
            if (x[i] < -TOLERANCIA) {
                return i;
            }
        }
        for (int j = 0; j < restricciones.size(); j++) {
            Restriccion r = restricciones.get(j);
            if (mejora(r.unidades(), r.w(), x) > TOLERANCIA) {
                return x.length + j;
            }
        }
        return -1;
    }

    /** Incentivo w - x(C) del grupo a desviarse con los pagos actuales. */
    private static double mejora(int[] unidades, double w, double[] x) {
        double mejora = w;
        for (int u : unidades) {
            mejora -= x[u];
        }
        return mejora;
    }

    private static void pivotar(double[][] inversa, double[] valores, double[] direccion, int sale) {
        int n = valores.length;
        for (int u = 0; u < n; u++) {
            inversa[sale][u] /= direccion[sale];
        }
        valores[sale] /= direccion[sale];
        for (int i = 0; i < n; i++) {
            if (i != sale) {
                for (int u = 0; u < n; u++) {
                    inversa[i][u] -= direccion[i] * inversa[sale][u];
                }
                valores[i] -= direccion[i] * valores[sale];
            }
        }
    }
}
