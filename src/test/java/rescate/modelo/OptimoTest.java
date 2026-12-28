package rescate.modelo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.OptionalDouble;
import java.util.Random;

import org.junit.jupiter.api.Test;

import rescate.csg.Exhaustiva;
import rescate.csg.Voraz;
import rescate.env.ZonaCatastrofe;

class OptimoTest {

    private static Map<Foco, List<Coalicion>> escenario(int unidades, int focos, int semilla) {
        List<Unidad> libres = ZonaCatastrofe.crearUnidades(unidades, semilla, false);
        Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
        for (Foco f : ZonaCatastrofe.crearFocos(focos, 1, 0, 1, new Random(~(long) semilla))) {
            minimales.put(f, Factibilidad.coalicionesMinimales(libres, f, 0));
        }
        return minimales;
    }

    private static double valor(Map<Foco, Coalicion> asignacion) {
        return asignacion.keySet().stream().mapToDouble(Foco::w).sum();
    }

    @Test
    void coincideConLaEnumeracionExhaustiva() {
        int vorazPeor = 0;
        for (int s = 0; s < 100; s++) {
            Map<Foco, List<Coalicion>> minimales = escenario(8, 5, s);
            double optimo = Optimo.valor(minimales).getAsDouble();
            assertEquals(valor(new Exhaustiva().formar(minimales)), optimo, "semilla " + s);
            vorazPeor += valor(new Voraz().formar(minimales)) < optimo ? 1 : 0;
        }
        // Si la voraz siempre alcanzara el óptimo, los escenarios serían demasiado fáciles para probar la búsqueda.
        assertTrue(vorazPeor > 0);
    }

    @Test
    void sinFocosAtendiblesEsCero() {
        assertEquals(OptionalDouble.of(0), Optimo.valor(Map.of()));
    }

    @Test
    void renunciaSiSuperaElLimiteDeEstados() {
        assertEquals(OptionalDouble.empty(), Optimo.valor(escenario(8, 5, 1), 1));
    }
}
