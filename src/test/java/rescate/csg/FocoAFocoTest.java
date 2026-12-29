package rescate.csg;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

import org.junit.jupiter.api.Test;

import rescate.env.ZonaCatastrofe;
import rescate.modelo.Coalicion;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;

class FocoAFocoTest {

    private static final EstrategiaCSG IDP = new FocoAFoco((v, cota, progreso) -> Idp.resolver(v));
    private static final EstrategiaCSG IP = new FocoAFoco(IpAnytime::resolver);

    /** Con el mismo orden de focos y los mismos desempates, resolver cada foco por separado equivale a la voraz. */
    @Test
    void coincideConLaVorazYElPerfilTerminaEnSuValor() {
        int asignados = 0;
        for (int s = 0; s < 40; s++) {
            Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
            for (Foco f : ZonaCatastrofe.crearFocos(5, 1, 0, 1, new Random(~(long) s))) {
                minimales.put(f, Factibilidad.coalicionesMinimales(ZonaCatastrofe.crearUnidades(10, s, s % 2 == 0), f, 0));
            }
            Map<Foco, Coalicion> voraz = new Voraz().formar(minimales);
            assertEquals(voraz, IDP.formar(minimales), "IDP, semilla " + s);
            List<Double> valores = new ArrayList<>(List.of(0.0));
            assertEquals(voraz, IP.formar(minimales, (valor, cota) -> valores.add(valor)), "IP, semilla " + s);
            assertEquals(voraz.keySet().stream().mapToDouble(Foco::w).sum(), valores.get(valores.size() - 1));
            assertEquals(valores.stream().sorted().toList(), valores, "el valor no debe bajar, semilla " + s);
            asignados += voraz.size();
        }
        assertTrue(asignados > 40, "focos asignados: " + asignados);
        assertEquals(Map.of(), IP.formar(Map.of()));
    }
}
