package rescate.csg;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

import org.junit.jupiter.api.Test;

import rescate.env.ZonaCatastrofe;
import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

class AleatoriaTest {

    private static final int SEMILLAS = 100;

    private static Unidad sanitario(String id) {
        return new Unidad(id, new int[] {1, 0, 0, 0, 0}, new Posicion(0, 0), 1);
    }

    private static Foco foco(String id, double requisito) {
        return new Foco(id, new double[] {requisito, 0, 0, 0, 0}, new Posicion(0, 0), 10, 1);
    }

    private static Coalicion coalicion(Unidad u) {
        return new Coalicion(List.of(new AgenteConRol(u, Especialidad.SANITARIA)));
    }

    private static Map<Foco, List<Coalicion>> minimales(List<Unidad> libres, List<Foco> focos) {
        Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
        for (Foco f : focos) {
            minimales.put(f, Factibilidad.coalicionesMinimales(libres, f, 0));
        }
        return minimales;
    }

    /** Escenario con focos que compiten por las unidades. */
    private static Map<Foco, List<Coalicion>> escenario(int semilla) {
        return minimales(ZonaCatastrofe.crearUnidades(8, semilla, false),
                ZonaCatastrofe.crearFocos(5, 1, 0, 1, new Random(~(long) semilla)));
    }

    private static Set<String> ids(Coalicion c) {
        Set<String> ids = new HashSet<>();
        c.miembros().forEach(m -> ids.add(m.unidad().id()));
        return ids;
    }

    @Test
    void laMismaSemillaDaLaMismaAsignacion() {
        for (int s = 0; s < SEMILLAS; s++) {
            assertEquals(new Aleatoria(s).formar(escenario(1)), new Aleatoria(s).formar(escenario(1)));
        }
    }

    @Test
    void asignaCoalicionesMinimalesSinRepetirUnidadesNiDejarFocosAtendibles() {
        for (int s = 0; s < SEMILLAS; s++) {
            Map<Foco, List<Coalicion>> minimales = escenario(s);
            Map<Foco, Coalicion> asignacion = new Aleatoria(s).formar(minimales);
            Set<String> ocupadas = new HashSet<>();
            asignacion.forEach((t, c) -> {
                assertTrue(minimales.get(t).contains(c));
                for (String id : ids(c)) {
                    assertTrue(ocupadas.add(id), "unidad repetida: " + id);
                }
            });
            minimales.forEach((t, coaliciones) -> {
                if (!asignacion.containsKey(t)) {
                    assertTrue(coaliciones.stream()
                            .noneMatch(c -> ids(c).stream().noneMatch(ocupadas::contains)));
                }
            });
        }
    }

    @Test
    void segunLaSemillaEligeCualquierFocoYCualquierCoalicion() {
        Unidad u1 = sanitario("u1");
        Unidad u2 = sanitario("u2");
        Foco t1 = foco("t1", 1);
        Foco t2 = foco("t2", 1);
        Set<Map<Foco, Coalicion>> unaUnidad = new HashSet<>();
        Set<Map<Foco, Coalicion>> unFoco = new HashSet<>();
        for (int s = 0; s < SEMILLAS; s++) {
            unaUnidad.add(new Aleatoria(s).formar(minimales(List.of(u1), List.of(t1, t2))));
            unFoco.add(new Aleatoria(s).formar(minimales(List.of(u1, u2), List.of(t1))));
        }
        assertEquals(Set.of(Map.of(t1, coalicion(u1)), Map.of(t2, coalicion(u1))), unaUnidad);
        assertEquals(Set.of(Map.of(t1, coalicion(u1)), Map.of(t1, coalicion(u2))), unFoco);
    }

    @Test
    void unFocoSinCoalicionFactibleQuedaSinAsignar() {
        assertEquals(Map.of(), new Aleatoria(1).formar(minimales(List.of(sanitario("u1")), List.of(foco("t1", 2)))));
    }
}
