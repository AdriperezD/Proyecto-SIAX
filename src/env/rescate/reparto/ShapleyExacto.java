package rescate.reparto;

import java.util.List;
import java.util.Map;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Valor de Shapley exacto (eq-shapley) del juego interno de la coalición. Recorre sus 2^|C| subgrupos,
 * lo que es viable porque las coaliciones minimales son pequeñas (Propiedad 1).
 *
 * <p>Un pago puede ser negativo si un subgrupo propio tiene una alternativa que vale más que w_t.
 */
public final class ShapleyExacto implements CriterioReparto {

    private final List<Foco> focos;
    private final double tau;

    /** {@code focos} son los focos pendientes T^r de la ronda, abierta en el instante {@code tau}. */
    public ShapleyExacto(List<Foco> focos, double tau) {
        this.focos = List.copyOf(focos);
        this.tau = tau;
    }

    @Override
    public Map<String, Double> repartir(Coalicion c, Foco t) {
        JuegoInterno juego = new JuegoInterno(c, t, focos, tau);
        int n = juego.jugadores();
        double[] valores = new double[1 << n];
        for (int s = 0; s < valores.length; s++) {
            valores[s] = juego.valor(s);
        }
        double[] pesos = pesos(n);
        double[] x = new double[n];
        for (int i = 0; i < n; i++) {
            int bit = 1 << i;
            for (int s = 0; s < valores.length; s++) {
                if ((s & bit) == 0) {
                    x[i] += pesos[Integer.bitCount(s)] * (valores[s | bit] - valores[s]);
                }
            }
        }
        return juego.pagos(x);
    }

    /** Pesos |S|! (n - |S| - 1)! / n! de eq-shapley según el tamaño de S. */
    private static double[] pesos(int n) {
        double[] pesos = new double[n];
        pesos[0] = 1.0 / n;
        for (int k = 1; k < n; k++) {
            pesos[k] = pesos[k - 1] * k / (n - k);
        }
        return pesos;
    }
}
