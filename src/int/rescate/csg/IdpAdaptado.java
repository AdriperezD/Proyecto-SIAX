package rescate.csg;

import java.util.List;
import java.util.Map;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * Programación dinámica adaptada de IDP a valores v(C, t). Donde IDP calcula lo mejor de cada coalición dividiéndola en
 * dos, aquí se calcula lo mejor que se obtiene con los primeros focos y cada conjunto de unidades: o el último de esos
 * focos queda sin atender, o lo atiende una de sus coaliciones y el resto de unidades se reparte entre los anteriores.
 * Es óptima en la ronda. Su memoria crece como focos · 2^unidades y no tiene ninguna solución hasta terminar.
 */
public final class IdpAdaptado implements EstrategiaCSG {

    /** Valores que caben en la tabla: 1 GiB, lo mismo que necesita {@link Idp} con el juego más grande que admite. */
    static final long CELDAS_MAXIMAS = 1L << 27;

    /**
     * {@inheritDoc}
     *
     * @throws IllegalArgumentException si la tabla necesita más de {@link #CELDAS_MAXIMAS}
     */
    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        Ronda ronda = new Ronda(minimales);
        int focos = ronda.focos.size();
        if (focos == 0) {
            return Map.of();
        }
        int unidades = ronda.unidades();
        // Del último foco solo interesa el resultado con todas las unidades, que no necesita guardarse.
        int filas = focos - 1;
        if (unidades > 27 || ((long) filas << unidades) > CELDAS_MAXIMAS) {
            throw new IllegalArgumentException("la tabla de " + unidades + " unidades candidatas y " + focos
                    + " focos atendibles supera el máximo de " + CELDAS_MAXIMAS + " valores");
        }
        int todas = (1 << unidades) - 1;
        // f[k][s] es lo máximo que se obtiene con los focos 0 a k y las unidades s.
        double[][] f = new double[filas][];
        for (int k = 0; k < filas; k++) {
            f[k] = k == 0 ? new double[todas + 1] : f[k - 1].clone();
            for (Ronda.Opcion o : ronda.opciones.get(k)) {
                int c = (int) o.unidades();
                int libres = todas ^ c;
                // Recorre todos los conjuntos que contienen a c: la unión de c con cada subconjunto de las demás.
                for (int resto = libres; ; resto = (resto - 1) & libres) {
                    double valor = o.valor() + (k == 0 ? 0 : f[k - 1][resto]);
                    if (valor > f[k][resto | c]) {
                        f[k][resto | c] = valor;
                    }
                    if (resto == 0) {
                        break;
                    }
                }
            }
        }
        // Recupera la solución del último foco al primero, repitiendo la decisión de cada uno.
        Ronda.Opcion[] elegidas = new Ronda.Opcion[focos];
        int libres = todas;
        for (int k = focos - 1; k >= 0; k--) {
            double mejor = k == 0 ? 0 : f[k - 1][libres];
            for (Ronda.Opcion o : ronda.opciones.get(k)) {
                int c = (int) o.unidades();
                if ((c & ~libres) == 0) {
                    double valor = o.valor() + (k == 0 ? 0 : f[k - 1][libres ^ c]);
                    if (valor > mejor) {
                        mejor = valor;
                        elegidas[k] = o;
                    }
                }
            }
            if (elegidas[k] != null) {
                libres ^= (int) elegidas[k].unidades();
            }
        }
        return ronda.asignacion(elegidas);
    }
}
