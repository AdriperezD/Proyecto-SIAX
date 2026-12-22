package rescate.env;

import java.util.ArrayList;
import java.util.List;
import java.util.Random;

import cartago.Artifact;
import jason.asSyntax.Atom;
import rescate.modelo.Especialidad;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

/**
 * Zona de catástrofe: cuadrícula de {@link #LADO} x {@link #LADO} casillas, instante actual de
 * simulación y estado de las unidades de rescate, que genera a partir de la semilla de la ejecución.
 */
public class ZonaCatastrofe extends Artifact {

    /** Lado de la cuadrícula, en casillas. */
    public static final int LADO = 20;

    /** Velocidades vel_i posibles de una unidad, en casillas por unidad de tiempo de simulación. */
    public static final List<Double> VELOCIDADES = List.of(1.0, 2.0, 3.0);

    /** Rango [mínimo, máximo] de la capacidad en la especialidad principal de cada unidad. */
    public static final int PRINCIPAL_MINIMA = 4;
    public static final int PRINCIPAL_MAXIMA = Unidad.CAPACIDAD_MAXIMA;

    /** Rango [mínimo, máximo] de la capacidad en el resto de especialidades. */
    public static final int SECUNDARIA_MINIMA = 1;
    public static final int SECUNDARIA_MAXIMA = 2;

    /**
     * Publica {@code dimensiones(Ancho, Alto)}, {@code instante(Tau)} y, por cada unidad,
     * {@code unidad(Id, Cap, X, Y, Vel)}.
     */
    void init(int semilla, int unidades) {
        defineObsProperty("dimensiones", LADO, LADO);
        defineObsProperty("instante", 0.0);
        for (Unidad u : generarUnidades(unidades, semilla)) {
            defineObsProperty("unidad", new Atom(u.id()), u.cap(), u.pos().x(), u.pos().y(), u.vel());
        }
    }

    /**
     * Genera {@code n} unidades (eq-unidad), con ids {@code u1} a {@code un}. Cada una tiene una
     * especialidad principal, elegida al azar, con capacidad en [PRINCIPAL_MINIMA, PRINCIPAL_MAXIMA], y
     * capacidad en [SECUNDARIA_MINIMA, SECUNDARIA_MAXIMA] en el resto, así que puede desempeñar
     * cualquier rol (eq-roles); la máscara del rol se aplica después, en {@link
     * rescate.modelo.AgenteConRol} (eq-mascara). Ocupa una casilla aleatoria de la cuadrícula y su
     * velocidad es una de {@link #VELOCIDADES}, elegida al azar. La misma semilla da siempre las mismas
     * unidades.
     */
    public static List<Unidad> generarUnidades(int n, long semilla) {
        if (n < 1) {
            throw new IllegalArgumentException("n debe ser >= 1: " + n);
        }
        Random azar = new Random(semilla);
        List<Unidad> unidades = new ArrayList<>(n);
        for (int i = 1; i <= n; i++) {
            int principal = azar.nextInt(Especialidad.K);
            int[] cap = new int[Especialidad.K];
            for (int e = 0; e < Especialidad.K; e++) {
                cap[e] = e == principal
                        ? azar.nextInt(PRINCIPAL_MINIMA, PRINCIPAL_MAXIMA + 1)
                        : azar.nextInt(SECUNDARIA_MINIMA, SECUNDARIA_MAXIMA + 1);
            }
            Posicion pos = new Posicion(azar.nextInt(LADO), azar.nextInt(LADO));
            double vel = VELOCIDADES.get(azar.nextInt(VELOCIDADES.size()));
            unidades.add(new Unidad("u" + i, cap, pos, vel));
        }
        return unidades;
    }
}
