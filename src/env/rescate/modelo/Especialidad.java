package rescate.modelo;

/**
 * Especialidades E = {S, B, K, X, D} del modelo (eq-unidad). El ordinal de cada constante es su
 * componente en los vectores de capacidades y de requisitos.
 */
public enum Especialidad {
    SANITARIA("sanitario"),
    EXTINCION("bombero"),
    CANINA("canino"),
    EXCARCELACION("excarcelacion"),
    AEREA("dron");

    /** Número de especialidades K. */
    public static final int K = values().length;

    private final String rol;

    Especialidad(String rol) {
        this.rol = rol;
    }

    /** Nombre del rol de la organización que desempeña quien aporta esta especialidad. */
    public String rol() {
        return rol;
    }

    /** Especialidad que corresponde a un rol de la organización. */
    public static Especialidad deRol(String rol) {
        for (Especialidad e : values()) {
            if (e.rol.equals(rol)) {
                return e;
            }
        }
        throw new IllegalArgumentException("rol desconocido: " + rol);
    }
}
