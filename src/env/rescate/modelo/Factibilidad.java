package rescate.modelo;

import java.util.ArrayList;
import java.util.List;

/**
 * Comprobación de factibilidad F^r(C, t) y enumeración de coaliciones minimales factibles. Es la
 * misma para todas las estrategias, de modo que las diferencias entre ellas se deben solo a la
 * búsqueda.
 */
public final class Factibilidad {

    private Factibilidad() {
    }

    /**
     * Cobertura (eq-cobertura): para cada especialidad e, la suma de cap_(i,e) de los miembros con rol
     * e alcanza req_(t,e). Solo cuenta la componente del rol de cada miembro (eq-mascara).
     */
    public static boolean cubre(Coalicion c, Foco t) {
        double[] suma = new double[Especialidad.K];
        for (AgenteConRol m : c.miembros()) {
            suma[m.rol().ordinal()] += m.aportacion();
        }
        for (Especialidad e : Especialidad.values()) {
            if (suma[e.ordinal()] < t.requisito(e)) {
                return false;
            }
        }
        return true;
    }

    /** Instante lleg^r(C, t) en que llega el último miembro de la coalición (eq-llegada). */
    public static double llegada(Coalicion c, Foco t, double tau) {
        double maximo = 0;
        for (AgenteConRol m : c.miembros()) {
            maximo = Math.max(maximo, m.unidad().tiempoViaje(t.loc()));
        }
        return tau + maximo;
    }

    /** F^r(C, t): cobertura (eq-cobertura) y llegada en plazo, {@code lleg^r(C, t) <= dl_t} (eq-llegada). */
    public static boolean esFactible(Coalicion c, Foco t, double tau) {
        return cubre(c, t) && llegada(c, t, tau) <= t.dl();
    }

    /**
     * Coaliciones minimales factibles para {@code t} con las unidades {@code libres} en el instante
     * {@code tau}, que son las únicas que necesita considerar la búsqueda (Propiedad 1). El orden del
     * resultado depende solo del orden de {@code libres}.
     *
     * <p>Como la coalición llega con su último miembro, solo pueden formar parte las unidades que
     * llegan en plazo por sí solas, y cualquier subconjunto de ellas también llega en plazo. Dentro de
     * ellas la cobertura es monótona y cada miembro solo aporta a la especialidad de su rol, así que
     * una coalición es minimal si y solo si todos sus roles son requeridos por {@code t} y, para cada
     * uno, sus miembros cubren el requisito y dejan de cubrirlo al retirar cualquiera de ellos.
     */
    public static List<Coalicion> coalicionesMinimales(List<Unidad> libres, Foco t, double tau) {
        List<Unidad> enPlazo = new ArrayList<>();
        for (Unidad u : libres) {
            if (tau + u.tiempoViaje(t.loc()) <= t.dl()) {
                enPlazo.add(u);
            }
        }
        Enumeracion enumeracion = new Enumeracion(t, enPlazo);
        enumeracion.cubrirDesde(0);
        return enumeracion.minimales;
    }

    /** Búsqueda en profundidad que cubre las especialidades requeridas una a una. */
    private static final class Enumeracion {
        private final Foco foco;
        private final List<Especialidad> requeridas;
        private final List<Unidad> candidatas;
        private final List<AgenteConRol> parcial = new ArrayList<>();
        private final List<Coalicion> minimales = new ArrayList<>();

        Enumeracion(Foco foco, List<Unidad> candidatas) {
            this.foco = foco;
            this.requeridas = List.copyOf(foco.especialidadesRequeridas());
            this.candidatas = candidatas;
        }

        /** Cubre de forma minimal la especialidad requerida k y las siguientes. */
        void cubrirDesde(int k) {
            if (k == requeridas.size()) {
                minimales.add(new Coalicion(parcial));
                return;
            }
            cubrir(k, 0, 0, Integer.MAX_VALUE);
        }

        /**
         * Añade unidades con el rol de la especialidad k, en orden creciente de índice a partir de
         * {@code desde}, hasta cubrir su requisito. {@code suma} y {@code minima} son la aportación
         * total y la menor de las ya añadidas con ese rol.
         */
        private void cubrir(int k, int desde, int suma, int minima) {
            Especialidad e = requeridas.get(k);
            double requisito = foco.requisito(e);
            if (suma >= requisito) {
                // Es minimal si retirar el miembro que menos aporta ya deja de cubrir el requisito.
                if (suma - minima < requisito) {
                    cubrirDesde(k + 1);
                }
                return;
            }
            for (int j = desde; j < candidatas.size(); j++) {
                Unidad u = candidatas.get(j);
                int aportacion = u.capacidad(e);
                if (aportacion == 0 || yaEsMiembro(u)) {
                    continue;
                }
                parcial.add(new AgenteConRol(u, e));
                cubrir(k, j + 1, suma + aportacion, Math.min(minima, aportacion));
                parcial.remove(parcial.size() - 1);
            }
        }

        /** Cada unidad desempeña un único rol en la coalición (eq-coalicion). */
        private boolean yaEsMiembro(Unidad u) {
            for (AgenteConRol m : parcial) {
                if (m.unidad().id().equals(u.id())) {
                    return true;
                }
            }
            return false;
        }
    }
}
