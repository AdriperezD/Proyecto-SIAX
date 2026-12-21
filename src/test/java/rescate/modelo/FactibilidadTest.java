package rescate.modelo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static rescate.modelo.Especialidad.EXTINCION;
import static rescate.modelo.Especialidad.SANITARIA;

import java.util.List;

import org.junit.jupiter.api.Test;

/** Comprueba la factibilidad con el ejemplo del Capítulo I de la memoria (velocidad 1, tau = 0). */
class FactibilidadTest {

    private static final Unidad U1 = new Unidad("u1", new int[] {2, 0, 0, 0, 0}, new Posicion(0, 1), 1);
    private static final Unidad U2 = new Unidad("u2", new int[] {1, 3, 0, 0, 0}, new Posicion(2, 1), 1);
    private static final Unidad U3 = new Unidad("u3", new int[] {2, 0, 0, 0, 0}, new Posicion(9, 7), 1);

    private static final Foco INCENDIO = new Foco("t1", new double[] {1, 2, 0, 0, 0}, new Posicion(1, 1), 3, 6);

    private static Coalicion coalicion(AgenteConRol... miembros) {
        return new Coalicion(List.of(miembros));
    }

    private static AgenteConRol con(Unidad u, Especialidad rol) {
        return new AgenteConRol(u, rol);
    }

    @Test
    void sanitarioYBomberoResuelvenElIncendio() {
        assertTrue(Factibilidad.esFactible(coalicion(con(U1, SANITARIA), con(U2, EXTINCION)), INCENDIO, 0));
    }

    @Test
    void u2SoloNoCubreElIncendioPorLaMascaraDelRol() {
        assertFalse(Factibilidad.cubre(coalicion(con(U2, EXTINCION)), INCENDIO));
        assertFalse(Factibilidad.cubre(coalicion(con(U2, SANITARIA)), INCENDIO));
    }

    @Test
    void laCoalicionLlegaConSuUltimoMiembro() {
        Coalicion conU3 = coalicion(con(U1, SANITARIA), con(U2, EXTINCION), con(U3, SANITARIA));
        assertTrue(Factibilidad.cubre(conU3, INCENDIO));
        assertEquals(14, Factibilidad.llegada(conU3, INCENDIO, 0));
        assertFalse(Factibilidad.esFactible(conU3, INCENDIO, 0));
    }

    @Test
    void llegarJustoEnElPlazoEsFactible() {
        Unidad lejos = new Unidad("u2", new int[] {1, 3, 0, 0, 0}, new Posicion(4, 1), 1);
        assertTrue(Factibilidad.esFactible(coalicion(con(U1, SANITARIA), con(lejos, EXTINCION)), INCENDIO, 0));
        assertFalse(Factibilidad.esFactible(coalicion(con(U1, SANITARIA), con(lejos, EXTINCION)), INCENDIO, 0.5));
    }
}
