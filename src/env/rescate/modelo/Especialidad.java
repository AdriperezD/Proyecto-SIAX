package rescate.modelo;

/**
 * Especialidades E = {S, B, K, X, D} del modelo (eq-unidad). El ordinal de cada constante es su
 * componente en los vectores de capacidades y de requisitos.
 */
public enum Especialidad {
    SANITARIA,
    EXTINCION,
    CANINA,
    EXCARCELACION,
    AEREA;

    /** Número de especialidades K. */
    public static final int K = values().length;
}
