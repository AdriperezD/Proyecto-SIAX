package rescate.env;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.HashSet;
import java.util.List;
import java.util.Random;
import java.util.Set;

import org.junit.jupiter.api.Test;

import rescate.modelo.Especialidad;
import rescate.modelo.Foco;
import rescate.modelo.Unidad;

class ZonaCatastrofeTest {

    @Test
    void laMismaSemillaGeneraLasMismasUnidades() {
        assertEquals(ZonaCatastrofe.crearUnidades(25, 7, false), ZonaCatastrofe.crearUnidades(25, 7, false));
    }

    @Test
    void semillasDistintasGeneranUnidadesDistintas() {
        assertNotEquals(ZonaCatastrofe.crearUnidades(25, 7, false), ZonaCatastrofe.crearUnidades(25, 8, false));
    }

    @Test
    void generaNUnidadesConIdsConsecutivos() {
        List<Unidad> unidades = ZonaCatastrofe.crearUnidades(3, 1, false);
        assertEquals(List.of("u1", "u2", "u3"), unidades.stream().map(Unidad::id).toList());
    }

    @Test
    void cadaUnidadDestacaEnUnaEspecialidad() {
        for (Unidad u : ZonaCatastrofe.crearUnidades(100, 3, false)) {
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
        for (Unidad u : ZonaCatastrofe.crearUnidades(1000, 3, false)) {
            numeroDeRoles.add(u.roles().size());
        }
        assertEquals(Set.of(1, 2, 3, 4, 5), numeroDeRoles);
    }

    @Test
    void lasEspecializadasSoloSeDiferencianEnTenerUnUnicoRol() {
        List<Unidad> polivalentes = ZonaCatastrofe.crearUnidades(100, 3, false);
        List<Unidad> especializadas = ZonaCatastrofe.crearUnidades(100, 3, true);
        for (int i = 0; i < 100; i++) {
            Unidad p = polivalentes.get(i);
            Unidad e = especializadas.get(i);
            assertEquals(1, e.roles().size());
            assertTrue(e.capacidad(e.roles().iterator().next()) >= ZonaCatastrofe.PRINCIPAL_MINIMA);
            assertEquals(new Unidad(p.id(), e.cap(), p.pos(), p.vel()), e);
        }
    }

    @Test
    void cadaUnidadEstaEnLaCuadricula() {
        for (Unidad u : ZonaCatastrofe.crearUnidades(100, 3, false)) {
            assertTrue(u.pos().x() >= 0 && u.pos().x() < ZonaCatastrofe.LADO, u.toString());
            assertTrue(u.pos().y() >= 0 && u.pos().y() < ZonaCatastrofe.LADO, u.toString());
        }
    }

    @Test
    void lasVelocidadesSonUnoDosOTresYAparecenTodas() {
        Set<Double> velocidades = new HashSet<>();
        for (Unidad u : ZonaCatastrofe.crearUnidades(100, 3, false)) {
            velocidades.add(u.vel());
        }
        assertEquals(Set.of(1.0, 2.0, 3.0), velocidades);
    }

    @Test
    void laMismaSemillaGeneraLosMismosFocos() {
        assertEquals(ZonaCatastrofe.crearFocos(30, 1, 0, 1, new Random(7)),
                ZonaCatastrofe.crearFocos(30, 1, 0, 1, new Random(7)));
        assertNotEquals(ZonaCatastrofe.crearFocos(30, 1, 0, 1, new Random(7)),
                ZonaCatastrofe.crearFocos(30, 1, 0, 1, new Random(8)));
    }

    @Test
    void losFocosRespetanLosRangosYNumeranDesdeElPrimero() {
        List<Foco> focos = ZonaCatastrofe.crearFocos(100, 4, 50, 1, new Random(3));
        assertEquals("t4", focos.get(0).id());
        assertEquals("t103", focos.get(99).id());
        for (Foco f : focos) {
            int requeridas = f.especialidadesRequeridas().size();
            assertTrue(requeridas >= ZonaCatastrofe.REQUERIDAS_MINIMAS
                    && requeridas <= ZonaCatastrofe.REQUERIDAS_MAXIMAS, f.toString());
            assertTrue(f.loc().x() >= 0 && f.loc().x() < ZonaCatastrofe.LADO, f.toString());
            assertTrue(f.loc().y() >= 0 && f.loc().y() < ZonaCatastrofe.LADO, f.toString());
            assertTrue(f.dl() >= 50 + ZonaCatastrofe.HOLGURA_MINIMA
                    && f.dl() <= 50 + ZonaCatastrofe.HOLGURA_MAXIMA, f.toString());
        }
    }

    @Test
    void laHolguraSoloCambiaLosPlazos() {
        List<Foco> normales = ZonaCatastrofe.crearFocos(100, 1, 50, 1, new Random(3));
        for (double holgura : new double[] {0.01, 0.5, 2}) {
            List<Foco> focos = ZonaCatastrofe.crearFocos(100, 1, 50, holgura, new Random(3));
            for (int i = 0; i < 100; i++) {
                Foco normal = normales.get(i);
                Foco f = focos.get(i);
                assertEquals(50 + Math.max(1, Math.round(holgura * (normal.dl() - 50))), f.dl());
                assertEquals(normal.loc(), f.loc());
                assertEquals(normal.w(), f.w());
                for (Especialidad e : Especialidad.values()) {
                    assertEquals(normal.requisito(e), f.requisito(e));
                }
            }
        }
    }

    @Test
    void elCalendarioReparteTodosLosFocosEnSusRangos() {
        for (int semilla = -50; semilla < 50; semilla++) {
            List<ZonaCatastrofe.Aparicion> calendario = ZonaCatastrofe.crearCalendario(30, semilla);
            assertEquals(30, calendario.stream().mapToInt(ZonaCatastrofe.Aparicion::focos).sum());
            assertEquals(0, calendario.get(0).instante());
            for (int i = 0; i < calendario.size(); i++) {
                int focos = calendario.get(i).focos();
                assertTrue(focos >= 1 && focos <= ZonaCatastrofe.APARICION_MAXIMA, calendario.toString());
                if (i > 0) {
                    int intervalo = calendario.get(i).instante() - calendario.get(i - 1).instante();
                    assertTrue(intervalo >= ZonaCatastrofe.INTERVALO_MINIMO
                            && intervalo <= ZonaCatastrofe.INTERVALO_MAXIMO, calendario.toString());
                }
            }
        }
    }

    @Test
    void elCalendarioSoloDependeDeLaSemilla() {
        assertEquals(ZonaCatastrofe.crearCalendario(30, 7), ZonaCatastrofe.crearCalendario(30, 7));
        assertNotEquals(ZonaCatastrofe.crearCalendario(30, 7), ZonaCatastrofe.crearCalendario(30, 8));
    }

    @Test
    void rechazaMenosDeUnaUnidad() {
        assertThrows(IllegalArgumentException.class, () -> ZonaCatastrofe.crearUnidades(0, 1, false));
    }

    @Test
    void lasAveriasSiguenLaProbabilidadYOcurrenDuranteElViaje() {
        int averias = 0;
        for (int viaje = 1; viaje <= 10_000; viaje++) {
            int averia = ZonaCatastrofe.sortearAveria(7, "u1", viaje, 0.1, 4);
            assertTrue(averia >= 0 && averia <= 4);
            averias += averia > 0 ? 1 : 0;
            assertEquals(averia, ZonaCatastrofe.sortearAveria(7, "u1", viaje, 0.1, 4));
            assertEquals(0, ZonaCatastrofe.sortearAveria(7, "u1", viaje, 0, 4));
            // Quien se avería con una probabilidad también lo hace con otra mayor.
            assertTrue(averia == 0 || ZonaCatastrofe.sortearAveria(7, "u1", viaje, 0.3, 4) > 0);
        }
        assertEquals(1000, averias, 100);
    }

    @Test
    void lasAveriasDeSemillasConsecutivasNoSeRepitenEnOtraUnidad() {
        int iguales = 0;
        for (int semilla = 1; semilla <= 1000; semilla++) {
            iguales += ZonaCatastrofe.sortearAveria(semilla + 1, "u10", 1, 1, 1000)
                    == ZonaCatastrofe.sortearAveria(semilla, "u20", 1, 1, 1000) ? 1 : 0;
        }
        // Por azar coincide uno de cada mil instantes.
        assertTrue(iguales < 10, "averías iguales: " + iguales);
    }

    @Test
    void sinDesplazamientoNoHayAveria() {
        assertEquals(0, ZonaCatastrofe.sortearAveria(7, "u1", 1, 1, 0));
    }
}
