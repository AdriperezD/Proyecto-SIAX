package rescate.env;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;

import org.junit.jupiter.api.Test;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

/** Comprueba las transiciones de estado del foco, con plazo dl = 3. */
class TareaTest {

    private static final Foco FOCO = new Foco("t1", new double[] {2, 0, 0, 0, 0}, new Posicion(1, 1), 3, 6);

    /** Coalición de un sanitario que ya está en el foco. */
    private static Coalicion sanitario(int capacidad) {
        Unidad u = new Unidad("u1", new int[] {capacidad, 0, 0, 0, 0}, FOCO.loc(), 1);
        return new Coalicion(List.of(new AgenteConRol(u, Especialidad.SANITARIA)));
    }

    @Test
    void factibleQuedaResueltoInclusoJustoEnElPlazo() {
        assertEquals(Tarea.Estado.RESUELTO, Tarea.trasAtender(sanitario(2), FOCO, 3));
    }

    @Test
    void sinCoberturaVuelveAPendienteSiQuedaPlazo() {
        assertEquals(Tarea.Estado.PENDIENTE, Tarea.trasAtender(sanitario(1), FOCO, 2));
    }

    @Test
    void sinCoberturaCaducaSiNoQuedaPlazo() {
        assertEquals(Tarea.Estado.CADUCADO, Tarea.trasAtender(sanitario(1), FOCO, 3));
    }

    @Test
    void fueraDePlazoCaduca() {
        assertEquals(Tarea.Estado.CADUCADO, Tarea.trasAtender(sanitario(2), FOCO, 3.5));
    }

    @Test
    void unFocoAbiertoCaducaSoloCuandoSeSuperaElPlazo() {
        for (Tarea.Estado abierto : List.of(Tarea.Estado.PENDIENTE, Tarea.Estado.ASIGNADO)) {
            assertFalse(Tarea.debeCaducar(abierto, FOCO, 3));
            assertTrue(Tarea.debeCaducar(abierto, FOCO, 3.5));
        }
    }

    @Test
    void unFocoCerradoNoCaduca() {
        assertFalse(Tarea.debeCaducar(Tarea.Estado.RESUELTO, FOCO, 3.5));
        assertFalse(Tarea.debeCaducar(Tarea.Estado.CADUCADO, FOCO, 3.5));
    }
}
