package rescate.modelo;

import java.util.Arrays;
import java.util.EnumSet;
import java.util.Objects;
import java.util.Set;

/**
 * Foco de emergencia (eq-foco): requisitos mínimos {@code req} por especialidad, ubicación
 * {@code loc}, instante límite {@code dl} en tiempo absoluto de simulación y valor {@code w}.
 */
public record Foco(String id, double[] req, Posicion loc, double dl, double w) {

    public Foco {
        Objects.requireNonNull(id, "id");
        Objects.requireNonNull(loc, "loc");
        if (req.length != Especialidad.K) {
            throw new IllegalArgumentException(id + ": req debe tener " + Especialidad.K + " componentes");
        }
        req = req.clone();
        boolean algunoPositivo = false;
        for (double r : req) {
            if (!(r >= 0 && Double.isFinite(r))) {
                throw new IllegalArgumentException(id + ": requisito no válido: " + r);
            }
            algunoPositivo |= r > 0;
        }
        // Un foco sin requisitos lo resolvería la coalición vacía, que eq-coalicion no admite.
        if (!algunoPositivo) {
            throw new IllegalArgumentException(id + ": el foco debe requerir alguna especialidad");
        }
        if (!(dl > 0 && Double.isFinite(dl))) {
            throw new IllegalArgumentException(id + ": dl debe ser positivo: " + dl);
        }
        if (!(w > 0 && Double.isFinite(w))) {
            throw new IllegalArgumentException(id + ": w debe ser positivo: " + w);
        }
    }

    @Override
    public double[] req() {
        return req.clone();
    }

    /** Componente req_(t,e). */
    public double requisito(Especialidad e) {
        return req[e.ordinal()];
    }

    /** Especialidades con requisito positivo, las únicas que aparecen en una coalición minimal. */
    public Set<Especialidad> especialidadesRequeridas() {
        Set<Especialidad> requeridas = EnumSet.noneOf(Especialidad.class);
        for (Especialidad e : Especialidad.values()) {
            if (requisito(e) > 0) {
                requeridas.add(e);
            }
        }
        return requeridas;
    }

    @Override
    public boolean equals(Object o) {
        return o instanceof Foco f && id.equals(f.id) && Arrays.equals(req, f.req) && loc.equals(f.loc)
                && Double.compare(dl, f.dl) == 0 && Double.compare(w, f.w) == 0;
    }

    @Override
    public int hashCode() {
        return Objects.hash(id, Arrays.hashCode(req), loc, dl, w);
    }

    @Override
    public String toString() {
        return "Foco[" + id + ", req=" + Arrays.toString(req) + ", loc=" + loc + ", dl=" + dl + ", w=" + w + "]";
    }
}
