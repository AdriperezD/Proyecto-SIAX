package rescate.reparto;

import java.util.Map;

/** Medidas del reparto de una coalición, comparables entre focos de distinto valor. */
public final class Medidas {

    private static final double TOLERANCIA = 1e-9;

    private Medidas() {
    }

    /**
     * Índice de Gini de los pagos de una coalición: 0 si todos reciben lo mismo y mayor cuanto más desigual
     * es el reparto. Con algún pago negativo dejaría de estar acotado por 1, así que no se admite.
     */
    public static double gini(Map<String, Double> pagos) {
        double diferencias = 0;
        double total = 0;
        for (double x : pagos.values()) {
            if (x < -TOLERANCIA) {
                throw new IllegalArgumentException("el índice de Gini no admite pagos negativos: " + pagos);
            }
            total += x;
            for (double y : pagos.values()) {
                diferencias += Math.abs(x - y);
            }
        }
        return diferencias / (2 * pagos.size() * total);
    }

    /**
     * Error de un reparto aproximado frente al exacto: media de |x_i - phi_i| entre los miembros, como
     * fracción del valor {@code w} repartido.
     */
    public static double errorRelativo(Map<String, Double> aproximado, Map<String, Double> exacto, double w) {
        double error = 0;
        for (Map.Entry<String, Double> e : exacto.entrySet()) {
            error += Math.abs(aproximado.get(e.getKey()) - e.getValue());
        }
        return error / (exacto.size() * w);
    }
}
