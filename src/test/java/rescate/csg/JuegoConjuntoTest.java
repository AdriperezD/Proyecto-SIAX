package rescate.csg;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assertions.fail;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;

import org.junit.jupiter.api.Test;

import rescate.env.ZonaCatastrofe;
import rescate.modelo.Coalicion;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

/** Comprueba IDP e IP como algoritmos de CSG puros, aplicados a una ronda y adaptados a valores v(C, t). */
class JuegoConjuntoTest {

    private static final double SIN_COTA = Double.POSITIVE_INFINITY;
    private static final EstrategiaCSG.Progreso SIN_PROGRESO = (valor, cota) -> { };

    private static Unidad sanitario(String id) {
        return new Unidad(id, new int[] {1, 0, 0, 0, 0}, new Posicion(0, 0), 1);
    }

    private static Foco foco(String id, double requisito, double w) {
        return new Foco(id, new double[] {requisito, 0, 0, 0, 0}, new Posicion(0, 0), 10, w);
    }

    private static Map<Foco, List<Coalicion>> minimales(List<Unidad> libres, List<Foco> focos) {
        Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
        for (Foco f : focos) {
            minimales.put(f, Factibilidad.coalicionesMinimales(libres, f, 0));
        }
        return minimales;
    }

    /** Valor óptimo por fuerza bruta: la coalición del primer jugador libre, con cualquiera de los demás. */
    private static double optimo(double[] v, int libres) {
        if (libres == 0) {
            return 0;
        }
        int primero = Integer.lowestOneBit(libres);
        int resto = libres ^ primero;
        double mejor = v[libres];
        for (int otros = resto; otros != 0; otros = (otros - 1) & resto) {
            mejor = Math.max(mejor, v[primero | (otros ^ resto)] + optimo(v, otros));
        }
        return mejor;
    }

    private static void comprobarEstructura(double[] v, List<Integer> estructura, double optimo, String caso) {
        int vistos = 0;
        double valor = 0;
        for (int c : estructura) {
            assertTrue(c != 0 && (vistos & c) == 0, caso + ": coaliciones vacías o solapadas " + estructura);
            vistos |= c;
            valor += v[c];
        }
        assertEquals(v.length - 1, vistos, caso + ": faltan jugadores");
        assertEquals(optimo, valor, caso);
    }

    @Test
    void losAlgoritmosPurosAlcanzanElOptimo() {
        Random azar = new Random(1);
        for (int n = 1; n <= 9; n++) {
            for (int i = 0; i < 60; i++) {
                // Con valores enteros las sumas son exactas. El exponente favorece coaliciones pequeñas o grandes, y
                // un tercio de los casos tiene casi todos los valores a 0.
                double exponente = 0.5 + azar.nextDouble();
                double[] v = new double[1 << n];
                for (int c = 1; c < v.length; c++) {
                    boolean cero = i % 3 == 0 && azar.nextInt(10) > 0;
                    v[c] = cero ? 0 : azar.nextInt((int) (100 * Math.pow(Integer.bitCount(c), exponente)));
                }
                double optimo = optimo(v, v.length - 1);
                String caso = "n=" + n + ", caso " + i;
                comprobarEstructura(v, Idp.resolver(v), optimo, "IDP, " + caso);
                comprobarEstructura(v, IpAnytime.resolver(v, SIN_COTA, SIN_PROGRESO), optimo, "IP, " + caso);
                comprobarEstructura(v, IpAnytime.resolver(v, optimo, SIN_PROGRESO), optimo, "IP con cota, " + caso);
            }
        }
    }

    /** Todas las estrategias exactas coinciden en el valor y en los dos criterios de desempate. */
    @Test
    void coincideConLaExhaustivaEnValorYDesempates() {
        int mejoresQueLaVoraz = 0;
        for (int s = 0; s < 40; s++) {
            Map<Foco, List<Coalicion>> minimales = minimales(ZonaCatastrofe.crearUnidades(8, s, s % 2 == 0),
                    ZonaCatastrofe.crearFocos(4, 1, 0, 1, new Random(~(long) s)));
            Map<Foco, Coalicion> exhaustiva = new Exhaustiva().formar(minimales);
            for (EstrategiaCSG e : List.of(new Idp(), new IpAnytime(), new IdpAdaptado(), new IpAnytimeAdaptado())) {
                Map<Foco, Coalicion> asignacion = e.formar(minimales);
                String caso = e.getClass().getSimpleName() + ", semilla " + s;
                Set<String> ocupadas = new HashSet<>();
                asignacion.forEach((t, c) -> {
                    assertTrue(minimales.get(t).contains(c), caso);
                    c.miembros().forEach(m -> assertTrue(ocupadas.add(m.unidad().id()), caso + ", repetida: " + m));
                });
                assertEquals(valor(exhaustiva), valor(asignacion), caso);
                assertEquals(unidades(exhaustiva), unidades(asignacion), caso);
                assertEquals(llegadas(exhaustiva), llegadas(asignacion), 1e-9, caso);
            }
            mejoresQueLaVoraz += valor(exhaustiva) > valor(new Voraz().formar(minimales)) ? 1 : 0;
        }
        // Si la voraz siempre acertara, los escenarios serían demasiado fáciles para probar algo.
        assertTrue(mejoresQueLaVoraz > 0);
    }

    private static double valor(Map<Foco, Coalicion> asignacion) {
        return asignacion.keySet().stream().mapToDouble(Foco::w).sum();
    }

    private static int unidades(Map<Foco, Coalicion> asignacion) {
        return asignacion.values().stream().mapToInt(c -> c.miembros().size()).sum();
    }

    private static double llegadas(Map<Foco, Coalicion> asignacion) {
        return asignacion.entrySet().stream().mapToDouble(e -> Factibilidad.llegada(e.getValue(), e.getKey(), 0)).sum();
    }

    @Test
    void sinFocosAtendiblesNoAsignaNada() {
        Map<Foco, List<Coalicion>> imposible = minimales(List.of(sanitario("u1")), List.of(foco("t1", 2, 1)));
        for (EstrategiaCSG e : List.of(new Idp(), new IpAnytime(), new IdpAdaptado(), new IpAnytimeAdaptado())) {
            assertEquals(Map.of(), e.formar(Map.of()));
            assertEquals(Map.of(), e.formar(imposible));
        }
    }

    @Test
    void idpNoTieneSolucionesHastaTerminar() {
        Map<Foco, List<Coalicion>> minimales = minimales(List.of(sanitario("u1")), List.of(foco("t1", 1, 5)));
        for (EstrategiaCSG e : List.of(new Idp(), new IdpAdaptado())) {
            e.formar(minimales, (valor, cota) -> fail("solución intermedia: " + valor));
        }
    }

    /** Las soluciones mejoran hasta el óptimo, y la cota no crece ni queda nunca por debajo de él. */
    @Test
    void elPerfilDeIpLlegaAlOptimoSinQueLaCotaBajeDeEl() {
        comprobarPerfil(new IpAnytime());
        comprobarPerfil(new IpAnytimeAdaptado());
    }

    private static void comprobarPerfil(EstrategiaCSG ip) {
        int conVarias = 0;
        for (int s = 0; s < 40; s++) {
            Map<Foco, List<Coalicion>> minimales = minimales(ZonaCatastrofe.crearUnidades(8, s, s % 2 == 0),
                    ZonaCatastrofe.crearFocos(4, 1, 0, 1, new Random(~(long) s)));
            double optimo = valor(new Exhaustiva().formar(minimales));
            formar.Medicion<Map<Foco, Coalicion>> m = formar.medir(p -> ip.formar(minimales, p));
            double valor = 0;
            double cota = Double.POSITIVE_INFINITY;
            for (formar.Solucion solucion : m.soluciones()) {
                assertTrue(solucion.valor() > valor, "semilla " + s + ": " + m.soluciones());
                assertTrue(solucion.cota() <= cota && solucion.cota() >= optimo, "semilla " + s + ": " + m.soluciones());
                valor = solucion.valor();
                cota = solucion.cota();
            }
            assertEquals(optimo, valor, "semilla " + s);
            conVarias += m.soluciones().size() > 1 ? 1 : 0;
        }
        assertTrue(conVarias > 0);
    }

    @Test
    void rechazaRondasDemasiadoGrandesYValoresNoEnteros() {
        List<Unidad> libres = new ArrayList<>();
        for (int i = 1; i <= JuegoConjunto.JUGADORES_MAXIMOS; i++) {
            libres.add(sanitario("u" + i));
        }
        Map<Foco, List<Coalicion>> grande = minimales(libres, List.of(foco("t1", 1, 5)));
        assertThrows(IllegalArgumentException.class, () -> new Idp().formar(grande));
        Map<Foco, List<Coalicion>> noEntero = minimales(libres.subList(0, 1), List.of(foco("t1", 1, 0.5)));
        assertThrows(IllegalArgumentException.class, () -> new Idp().formar(noEntero));
        // Con un solo foco la tabla está vacía; con dos, tiene 2^28 valores.
        List<Unidad> muchas = new ArrayList<>(libres);
        muchas.add(sanitario("u27"));
        muchas.add(sanitario("u28"));
        Map<Foco, List<Coalicion>> tabla = minimales(muchas, List.of(foco("t1", 1, 5), foco("t2", 1, 5)));
        assertThrows(IllegalArgumentException.class, () -> new IdpAdaptado().formar(tabla));
        assertEquals(10, valor(new IpAnytimeAdaptado().formar(tabla)));
    }
}
