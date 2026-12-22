package rescate.env;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

import org.junit.jupiter.api.Test;

import rescate.modelo.Unidad;

class ZonaCatastrofeTest {

    @Test
    void laMismaSemillaGeneraLasMismasUnidades() {
        assertEquals(ZonaCatastrofe.generarUnidades(25, 7), ZonaCatastrofe.generarUnidades(25, 7));
    }

    @Test
    void semillasDistintasGeneranUnidadesDistintas() {
        assertNotEquals(ZonaCatastrofe.generarUnidades(25, 7), ZonaCatastrofe.generarUnidades(25, 8));
    }

    @Test
    void generaNUnidadesConIdsConsecutivos() {
        List<Unidad> unidades = ZonaCatastrofe.generarUnidades(3, 1);
        assertEquals(List.of("u1", "u2", "u3"), unidades.stream().map(Unidad::id).toList());
    }

    @Test
    void cadaUnidadDestacaEnUnaEspecialidad() {
        for (Unidad u : ZonaCatastrofe.generarUnidades(100, 3)) {
            int principales = 0;
            for (int c : u.cap()) {
                if (c >= ZonaCatastrofe.PRINCIPAL_MINIMA && c <= ZonaCatastrofe.PRINCIPAL_MAXIMA) {
                    principales++;
                } else {
                    assertTrue(c >= ZonaCatastrofe.SECUNDARIA_MINIMA && c <= ZonaCatastrofe.SECUNDARIA_MAXIMA,
                            u.toString());
                }
            }
            assertEquals(1, principales, u.toString());
        }
    }

    @Test
    void hayUnidadesEspecializadasYPolivalentes() {
        Set<Integer> numeroDeRoles = new HashSet<>();
        for (Unidad u : ZonaCatastrofe.generarUnidades(1000, 3)) {
            numeroDeRoles.add(u.roles().size());
        }
        assertEquals(Set.of(1, 2, 3, 4, 5), numeroDeRoles);
    }

    @Test
    void cadaUnidadEstaEnLaCuadricula() {
        for (Unidad u : ZonaCatastrofe.generarUnidades(100, 3)) {
            assertTrue(u.pos().x() >= 0 && u.pos().x() < ZonaCatastrofe.LADO, u.toString());
            assertTrue(u.pos().y() >= 0 && u.pos().y() < ZonaCatastrofe.LADO, u.toString());
        }
    }

    @Test
    void lasVelocidadesSonUnoDosOTresYAparecenTodas() {
        Set<Double> velocidades = new HashSet<>();
        for (Unidad u : ZonaCatastrofe.generarUnidades(100, 3)) {
            velocidades.add(u.vel());
        }
        assertEquals(Set.of(1.0, 2.0, 3.0), velocidades);
    }

    @Test
    void rechazaMenosDeUnaUnidad() {
        assertThrows(IllegalArgumentException.class, () -> ZonaCatastrofe.generarUnidades(0, 1));
    }
}
