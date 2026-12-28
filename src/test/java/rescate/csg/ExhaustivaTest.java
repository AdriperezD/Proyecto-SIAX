package rescate.csg;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.concurrent.atomic.AtomicInteger;

import org.junit.jupiter.api.Test;

import rescate.env.ZonaCatastrofe;
import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

class ExhaustivaTest {

    private static final int SEMILLAS = 30;

    private static Unidad sanitario(String id) {
        return new Unidad(id, new int[] {1, 0, 0, 0, 0}, new Posicion(0, 0), 1);
    }

    private static Foco foco(String id, double requisito, double w) {
        return new Foco(id, new double[] {requisito, 0, 0, 0, 0}, new Posicion(0, 0), 10, w);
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

    private static double valor(Map<Foco, Coalicion> asignacion) {
        return asignacion.keySet().stream().mapToDouble(Foco::w).sum();
    }

    /**
     * Valor óptimo calculado directamente con la definición (eq-objetivo), sin usar las coaliciones
     * minimales: prueba a dejar cada unidad sin foco o a enviarla a cada foco con cada uno de sus roles.
     */
    private static double optimo(List<Unidad> libres, List<Foco> focos) {
        Map<Foco, List<AgenteConRol>> enviados = new LinkedHashMap<>();
        focos.forEach(t -> enviados.put(t, new ArrayList<>()));
        return optimoDesde(0, libres, enviados);
    }

    private static double optimoDesde(int i, List<Unidad> libres, Map<Foco, List<AgenteConRol>> enviados) {
        if (i == libres.size()) {
            double valor = 0;
            for (var e : enviados.entrySet()) {
                if (!e.getValue().isEmpty() && Factibilidad.esFactible(new Coalicion(e.getValue()), e.getKey(), 0)) {
                    valor += e.getKey().w();
                }
            }
            return valor;
        }
        double mejor = optimoDesde(i + 1, libres, enviados);
        for (List<AgenteConRol> miembros : enviados.values()) {
            for (Especialidad rol : libres.get(i).roles()) {
                miembros.add(new AgenteConRol(libres.get(i), rol));
                mejor = Math.max(mejor, optimoDesde(i + 1, libres, enviados));
                miembros.remove(miembros.size() - 1);
            }
        }
        return mejor;
    }

    @Test
    void alcanzaElOptimoDelProblemaCompletoConUnaSolucionValida() {
        int conValor = 0;
        for (int s = 0; s < SEMILLAS; s++) {
            List<Unidad> libres = ZonaCatastrofe.crearUnidades(5, s, false);
            List<Foco> focos = ZonaCatastrofe.crearFocos(3, 1, 0, 1, new Random(~(long) s));
            Map<Foco, List<Coalicion>> minimales = minimales(libres, focos);
            Map<Foco, Coalicion> asignacion = new Exhaustiva().formar(minimales);

            Set<String> ocupadas = new HashSet<>();
            asignacion.forEach((t, c) -> {
                assertTrue(minimales.get(t).contains(c));
                c.miembros().forEach(m -> assertTrue(ocupadas.add(m.unidad().id()), "unidad repetida: " + m));
            });
            assertEquals(optimo(libres, focos), valor(asignacion), "semilla " + s);
            conValor += asignacion.isEmpty() ? 0 : 1;
        }
        // Si casi ningún escenario tuviera solución, la comparación anterior no probaría nada.
        assertTrue(conValor > SEMILLAS / 2, "escenarios con solución: " + conValor);
    }

    @Test
    void renunciaAlFocoDeMayorValorSiBloqueaUnaCombinacionMejor() {
        Unidad u1 = sanitario("u1");
        Unidad u2 = sanitario("u2");
        Foco grande = foco("t1", 2, 5);
        Foco t2 = foco("t2", 1, 4);
        Foco t3 = foco("t3", 1, 4);
        Map<Foco, List<Coalicion>> minimales = minimales(List.of(u1, u2), List.of(grande, t2, t3));
        assertEquals(5, valor(new Voraz().formar(minimales)));
        assertEquals(Map.of(t2, coalicion(u1), t3, coalicion(u2)), new Exhaustiva().formar(minimales));
    }

    @Test
    void aIgualValorOcupaMenosUnidadesYLlegaAntes() {
        Unidad debil1 = sanitario("u1");
        Unidad debil2 = sanitario("u2");
        Unidad lejana = new Unidad("u3", new int[] {2, 0, 0, 0, 0}, new Posicion(3, 0), 1);
        Unidad cercana = new Unidad("u4", new int[] {2, 0, 0, 0, 0}, new Posicion(2, 0), 1);
        Foco t = foco("t1", 2, 5);
        // La pareja u1 y u2 ya está en el foco, pero una sola unidad basta, y u4 llega antes que u3.
        assertEquals(Map.of(t, coalicion(cercana)),
                new Exhaustiva().formar(minimales(List.of(debil1, debil2, lejana, cercana), List.of(t))));
    }

    @Test
    void unFocoSinCoalicionFactibleNoImpideAtenderElResto() {
        Unidad u1 = sanitario("u1");
        Foco imposible = foco("t1", 2, 9);
        Foco posible = foco("t2", 1, 1);
        assertEquals(Map.of(posible, coalicion(u1)),
                new Exhaustiva().formar(minimales(List.of(u1), List.of(imposible, posible))));
    }

    @Test
    void sinFocosAtendiblesNoAsignaNada() {
        assertEquals(Map.of(), new Exhaustiva().formar(Map.of()));
        assertEquals(Map.of(), new Exhaustiva().formar(minimales(List.of(sanitario("u1")), List.of(foco("t1", 2, 1)))));
    }

    @Test
    void avisaUnaVezDeLaPrimeraSolucion() {
        AtomicInteger avisos = new AtomicInteger();
        // La primera solución asigna t1, así que después se mejora: el aviso no se debe repetir.
        Map<Foco, List<Coalicion>> minimales = minimales(List.of(sanitario("u1"), sanitario("u2")),
                List.of(foco("t1", 2, 5), foco("t2", 1, 4), foco("t3", 1, 4)));
        assertEquals(8, valor(new Exhaustiva().formar(minimales, avisos::incrementAndGet)));
        assertEquals(1, avisos.get());
    }

    @Test
    void laMemoriaNoCreceConLasSolucionesRecorridas() {
        List<Unidad> libres = new ArrayList<>();
        List<Foco> focos = new ArrayList<>();
        for (int i = 1; i <= 8; i++) {
            libres.add(sanitario("u" + i));
            focos.add(foco("t" + i, 1, 1));
        }
        // Hay 1 441 729 soluciones: con un solo objeto de 16 bytes en cada una se superarían los 20 MB.
        Map<Foco, List<Coalicion>> minimales = minimales(libres, focos);
        double bytes = formar.medir(aviso -> new Exhaustiva().formar(minimales, aviso)).bytes();
        assertTrue(bytes < 100_000, "bytes: " + bytes);
    }
}
