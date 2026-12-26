package rescate.reparto;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.SplittableRandom;
import java.util.random.RandomGenerator;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Valor de Shapley aproximado: media de las contribuciones marginales en {@code m} órdenes de llegada
 * elegidos al azar. Como en {@link ShapleyExacto}, un pago puede ser negativo.
 */
public final class ShapleyAproximado implements CriterioReparto {

    private final List<Foco> focos;
    private final double tau;
    private final int m;
    private final long semilla;

    /** {@code focos} son los focos pendientes T^r de la ronda, abierta en el instante {@code tau}. */
    public ShapleyAproximado(List<Foco> focos, double tau, int m, long semilla) {
        if (m <= 0) {
            throw new IllegalArgumentException("el número de permutaciones debe ser positivo: " + m);
        }
        this.focos = List.copyOf(focos);
        this.tau = tau;
        this.m = m;
        this.semilla = semilla;
    }

    @Override
    public Map<String, Double> repartir(Coalicion c, Foco t) {
        JuegoInterno juego = new JuegoInterno(c, t, focos, tau);
        // La semilla incluye el foco para que cada reparto use otros órdenes y no dependa de cuáles se
        // hayan calculado antes.
        RandomGenerator azar = new SplittableRandom(semilla ^ t.id().hashCode());
        List<Integer> orden = new ArrayList<>();
        for (int i = 0; i < juego.jugadores(); i++) {
            orden.add(i);
        }
        double[] x = new double[juego.jugadores()];
        for (int k = 0; k < m; k++) {
            Collections.shuffle(orden, azar);
            int s = 0;
            double anterior = 0;
            for (int i : orden) {
                s |= 1 << i;
                double actual = juego.valor(s);
                x[i] += (actual - anterior) / m;
                anterior = actual;
            }
        }
        return juego.pagos(x);
    }
}
