package rescate.modelo;

/**
 * Comprobación de factibilidad F^r(C, t). Es la misma para todas las estrategias, de modo que las
 * diferencias entre ellas se deben solo a la búsqueda.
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

    /** F^r(C, t): cobertura (eq-cobertura) y llegada en plazo, lleg^r(C, t) <= dl_t (eq-llegada). */
    public static boolean esFactible(Coalicion c, Foco t, double tau) {
        return cubre(c, t) && llegada(c, t, tau) <= t.dl();
    }
}
