package rescate.modelo;

import java.util.Objects;

/** Agente con rol (i, e), con e en Rol(i) (eq-roles). */
public record AgenteConRol(Unidad unidad, Especialidad rol) {

    public AgenteConRol {
        Objects.requireNonNull(unidad, "unidad");
        Objects.requireNonNull(rol, "rol");
        if (unidad.capacidad(rol) == 0) {
            throw new IllegalArgumentException(unidad.id() + " no puede desempeñar el rol " + rol);
        }
    }

    /** Aportación cap_(i,e): la única componente no nula de cap_i^e (eq-mascara). */
    public int aportacion() {
        return unidad.capacidad(rol);
    }
}
