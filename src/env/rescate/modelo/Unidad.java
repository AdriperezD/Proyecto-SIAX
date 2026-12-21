package rescate.modelo;

import java.util.Arrays;
import java.util.EnumSet;
import java.util.Objects;
import java.util.Set;

/**
 * Estado de una unidad de rescate en una ronda (eq-unidad): vector de capacidades {@code cap},
 * posición {@code pos} y velocidad {@code vel} en casillas por unidad de tiempo de simulación.
 */
public record Unidad(String id, int[] cap, Posicion pos, double vel) {

    /** Valor máximo de cada componente de {@code cap}. */
    public static final int CAPACIDAD_MAXIMA = 5;

    public Unidad {
        Objects.requireNonNull(id, "id");
        Objects.requireNonNull(pos, "pos");
        if (cap.length != Especialidad.K) {
            throw new IllegalArgumentException(id + ": cap debe tener " + Especialidad.K + " componentes");
        }
        cap = cap.clone();
        for (int c : cap) {
            if (c < 0 || c > CAPACIDAD_MAXIMA) {
                throw new IllegalArgumentException(id + ": capacidad fuera de [0, " + CAPACIDAD_MAXIMA + "]: " + c);
            }
        }
        if (!(vel > 0 && Double.isFinite(vel))) {
            throw new IllegalArgumentException(id + ": vel debe ser positiva: " + vel);
        }
    }

    @Override
    public int[] cap() {
        return cap.clone();
    }

    /** Componente cap_(i,e). */
    public int capacidad(Especialidad e) {
        return cap[e.ordinal()];
    }

    /** Roles que puede desempeñar la unidad, Rol(i) (eq-roles). */
    public Set<Especialidad> roles() {
        Set<Especialidad> roles = EnumSet.noneOf(Especialidad.class);
        for (Especialidad e : Especialidad.values()) {
            if (capacidad(e) > 0) {
                roles.add(e);
            }
        }
        return roles;
    }

    /** Tiempo d(pos_i, destino) / vel_i que tarda en llegar a {@code destino} (eq-llegada). */
    public double tiempoViaje(Posicion destino) {
        return pos.distancia(destino) / vel;
    }

    @Override
    public boolean equals(Object o) {
        return o instanceof Unidad u && id.equals(u.id) && Arrays.equals(cap, u.cap)
                && pos.equals(u.pos) && Double.compare(vel, u.vel) == 0;
    }

    @Override
    public int hashCode() {
        return Objects.hash(id, Arrays.hashCode(cap), pos, vel);
    }

    @Override
    public String toString() {
        return "Unidad[" + id + ", cap=" + Arrays.toString(cap) + ", pos=" + pos + ", vel=" + vel + "]";
    }
}
