package rescate.modelo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static rescate.modelo.Especialidad.EXTINCION;
import static rescate.modelo.Especialidad.SANITARIA;

import java.util.List;

import org.junit.jupiter.api.Test;

class CoalicionTest {

    private static final Unidad U1 = new Unidad("u1", new int[] {2, 0, 0, 0, 0}, new Posicion(0, 1), 1);
    private static final Unidad U2 = new Unidad("u2", new int[] {1, 3, 0, 0, 0}, new Posicion(2, 1), 1);

    @Test
    void unaUnidadNoPuedeTenerDosRolesEnLaMismaCoalicion() {
        assertThrows(IllegalArgumentException.class,
                () -> new Coalicion(List.of(new AgenteConRol(U2, SANITARIA), new AgenteConRol(U2, EXTINCION))));
    }

    @Test
    void unaUnidadSoloAdoptaRolesEnLosQueTieneCapacidad() {
        assertThrows(IllegalArgumentException.class, () -> new AgenteConRol(U1, EXTINCION));
    }

    @Test
    void laIgualdadDeCoalicionesNoDependeDelOrden() {
        assertEquals(new Coalicion(List.of(new AgenteConRol(U1, SANITARIA), new AgenteConRol(U2, EXTINCION))),
                new Coalicion(List.of(new AgenteConRol(U2, EXTINCION), new AgenteConRol(U1, SANITARIA))));
    }
}
