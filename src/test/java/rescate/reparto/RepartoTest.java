package rescate.reparto;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static rescate.modelo.Especialidad.CANINA;
import static rescate.modelo.Especialidad.EXCARCELACION;
import static rescate.modelo.Especialidad.EXTINCION;
import static rescate.modelo.Especialidad.SANITARIA;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;

import org.junit.jupiter.api.Test;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

/** Comprueba los repartos y el núcleo con el ejemplo de la memoria (velocidad 1, tau = 0). */
class RepartoTest {

    private static final double DELTA = 1e-9;

    private static final Unidad U1 = new Unidad("u1", new int[] {2, 0, 0, 0, 0}, new Posicion(0, 1), 1);
    private static final Unidad U2 = new Unidad("u2", new int[] {1, 3, 0, 0, 0}, new Posicion(2, 1), 1);
    private static final Unidad U3 = new Unidad("u3", new int[] {2, 0, 0, 0, 0}, new Posicion(9, 7), 1);
    private static final Unidad U4 = new Unidad("u4", new int[] {0, 0, 2, 0, 0}, new Posicion(8, 9), 1);
    private static final Unidad U5 = new Unidad("u5", new int[] {0, 0, 0, 3, 0}, new Posicion(9, 8), 1);
    private static final List<Unidad> UNIDADES = List.of(U1, U2, U3, U4, U5);

    private static final Foco INCENDIO = new Foco("t1", new double[] {1, 2, 0, 0, 0}, new Posicion(1, 1), 3, 6);
    private static final Foco DERRUMBE = new Foco("t2", new double[] {1, 0, 1, 2, 0}, new Posicion(9, 9), 4, 8);
    private static final Foco BUSQUEDA = new Foco("t3", new double[] {0, 0, 1, 1, 0}, new Posicion(8, 8), 4, 7);
    private static final List<Foco> FOCOS = List.of(INCENDIO, DERRUMBE, BUSQUEDA);

    private static final Coalicion EN_INCENDIO = new Coalicion(
            List.of(new AgenteConRol(U1, SANITARIA), new AgenteConRol(U2, EXTINCION)));
    private static final Coalicion EN_DERRUMBE = new Coalicion(
            List.of(new AgenteConRol(U3, SANITARIA), new AgenteConRol(U4, CANINA), new AgenteConRol(U5, EXCARCELACION)));

    private static void assertPagos(Map<String, Double> esperados, Map<String, Double> pagos, double delta) {
        assertEquals(esperados.keySet(), pagos.keySet());
        esperados.forEach((id, x) -> assertEquals(x, pagos.get(id), delta, id));
    }

    private static Map<Foco, List<Coalicion>> minimales(List<Unidad> unidades, List<Foco> focos) {
        Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
        for (Foco t : focos) {
            minimales.put(t, Factibilidad.coalicionesMinimales(unidades, t, 0));
        }
        return minimales;
    }

    private static Estabilidad estabilidadDelEjemplo(CriterioReparto criterio) {
        Map<String, Double> pagos = new HashMap<>(criterio.repartir(EN_INCENDIO, INCENDIO));
        pagos.putAll(criterio.repartir(EN_DERRUMBE, DERRUMBE));
        return Estabilidad.comprobar(minimales(UNIDADES, FOCOS), pagos);
    }

    @Test
    void elIgualitarioDelEjemploNoEsEstable() {
        assertPagos(Map.of("u3", 8 / 3.0, "u4", 8 / 3.0, "u5", 8 / 3.0),
                new Igualitario().repartir(EN_DERRUMBE, DERRUMBE), DELTA);
        Estabilidad e = estabilidadDelEjemplo(new Igualitario());
        assertFalse(e.enNucleo());
        assertEquals(2, e.unidadesConIncentivo());
        assertEquals(7 - 16 / 3.0, e.incentivoMaximo(), DELTA);
    }

    @Test
    void elShapleyDelEjemploEsEstable() {
        ShapleyExacto shapley = new ShapleyExacto(FOCOS, 0);
        assertPagos(Map.of("u3", 1 / 3.0, "u4", 23 / 6.0, "u5", 23 / 6.0),
                shapley.repartir(EN_DERRUMBE, DERRUMBE), DELTA);
        assertEquals(new Estabilidad(true, 0, 0), estabilidadDelEjemplo(shapley));
    }

    @Test
    void laEstabilidadInternaSoloMiraLosSubgruposDeLaCoalicion() {
        Map<String, Double> iguales = new Igualitario().repartir(EN_DERRUMBE, DERRUMBE);
        Map<String, Double> shapley = new ShapleyExacto(FOCOS, 0).repartir(EN_DERRUMBE, DERRUMBE);
        // {u4, u5} podría atender la búsqueda, que vale más de lo que le da el igualitario.
        assertFalse(Estabilidad.enNucleoInterno(EN_DERRUMBE, DERRUMBE, FOCOS, 0, iguales));
        assertTrue(Estabilidad.enNucleoInterno(EN_DERRUMBE, DERRUMBE, FOCOS, 0, shapley));
    }

    /** Shapley no ve que u1 es sustituible por una unidad libre, así que solo es estable dentro de la coalición. */
    @Test
    void laCompetenciaExternaRompeElNucleoPeroNoLaEstabilidadInterna() {
        Unidad libre = new Unidad("libre", new int[] {2, 0, 0, 0, 0}, new Posicion(0, 1), 1);
        List<Foco> focos = List.of(INCENDIO);
        Map<Foco, List<Coalicion>> minimales = minimales(List.of(U1, U2, libre), focos);
        Map<String, Double> shapley = new ShapleyExacto(focos, 0).repartir(EN_INCENDIO, INCENDIO);
        assertPagos(Map.of("u1", 3.0, "u2", 3.0), shapley, DELTA);
        assertTrue(Estabilidad.enNucleoInterno(EN_INCENDIO, INCENDIO, focos, 0, shapley));
        assertEquals(new Estabilidad(false, 2, 3), Estabilidad.comprobar(minimales, shapley));
        // El único reparto estable da todo el valor a la unidad insustituible.
        assertTrue(Estabilidad.comprobar(minimales, Map.of("u1", 0.0, "u2", 6.0)).enNucleo());
    }

    @Test
    void elProporcionalPremiaLaParteDelRequisitoCubierta() {
        Posicion p = new Posicion(0, 0);
        Unidad a = new Unidad("a", new int[] {1, 0, 0, 0, 0}, p, 1);
        Unidad b = new Unidad("b", new int[] {3, 0, 0, 0, 0}, p, 1);
        Unidad c = new Unidad("c", new int[] {0, 5, 0, 0, 0}, p, 1);
        Foco t = new Foco("t", new double[] {4, 2, 0, 0, 0}, p, 1, 8);
        Coalicion coalicion = new Coalicion(List.of(new AgenteConRol(a, SANITARIA),
                new AgenteConRol(b, SANITARIA), new AgenteConRol(c, EXTINCION)));
        // Contribuciones 1/4, 3/4 y 1: lo que excede del requisito no cuenta.
        assertPagos(Map.of("a", 1.0, "b", 3.0, "c", 4.0), new Proporcional().repartir(coalicion, t), DELTA);
    }

    @Test
    void elShapleyAproximadoConvergeYEsReproducible() {
        Map<String, Double> exacto = new ShapleyExacto(FOCOS, 0).repartir(EN_DERRUMBE, DERRUMBE);
        Map<String, Double> aproximado = new ShapleyAproximado(FOCOS, 0, 20000, 7).repartir(EN_DERRUMBE, DERRUMBE);
        assertPagos(exacto, aproximado, 0.15);
        assertEquals(aproximado, new ShapleyAproximado(FOCOS, 0, 20000, 7).repartir(EN_DERRUMBE, DERRUMBE));
        Map<String, Double> pocas = new ShapleyAproximado(FOCOS, 0, 3, 7).repartir(EN_DERRUMBE, DERRUMBE);
        assertEquals(DERRUMBE.w(), pocas.values().stream().mapToDouble(x -> x).sum(), DELTA);
        assertThrows(IllegalArgumentException.class, () -> new ShapleyAproximado(FOCOS, 0, 0, 7));
    }

    @Test
    void giniDeLosPagosDeUnaCoalicion() {
        assertEquals(0, Medidas.gini(Map.of("a", 2.0, "b", 2.0)), DELTA);
        assertEquals(0.5, Medidas.gini(Map.of("a", 0.0, "b", 6.0)), DELTA);
        assertEquals(0.25, Medidas.gini(Map.of("a", 1.0, "b", 3.0)), DELTA);
        assertThrows(IllegalArgumentException.class, () -> Medidas.gini(Map.of("a", -2.0, "b", 8.0)));
    }

    @Test
    void errorRelativoAlValorRepartido() {
        Map<String, Double> exacto = Map.of("a", 1.0, "b", 3.0);
        assertEquals(0, Medidas.errorRelativo(exacto, exacto, 4), DELTA);
        // Cada unidad se desvía 1 de un total de 4.
        assertEquals(0.25, Medidas.errorRelativo(Map.of("a", 2.0, "b", 2.0), exacto, 4), DELTA);
    }

    /** En el ejemplo existe un reparto estable; si tres parejas valen lo mismo, ninguno lo es. */
    @Test
    void minimoPagoTotalEstable() {
        assertEquals(INCENDIO.w() + DERRUMBE.w(), RepartoEstable.minimoPagoTotal(minimales(UNIDADES, FOCOS)), DELTA);
        Posicion p = new Posicion(0, 0);
        List<Unidad> iguales = new ArrayList<>();
        for (String id : List.of("a", "b", "c")) {
            iguales.add(new Unidad(id, new int[] {1, 0, 0, 0, 0}, p, 1));
        }
        Foco pareja = new Foco("t", new double[] {2, 0, 0, 0, 0}, p, 1, 6);
        // Cada pareja exige 6, así que hacen falta 3 por unidad, 9 en total, y el foco solo vale 6.
        assertEquals(9, RepartoEstable.minimoPagoTotal(minimales(iguales, List.of(pareja))), DELTA);
        assertEquals(0, RepartoEstable.minimoPagoTotal(Map.of()), DELTA);
    }

    /** Un subgrupo con una alternativa mejor que el foco asignado hace negativo el pago del otro miembro. */
    @Test
    void unPagoNegativoNoPerteneceAlNucleo() {
        Foco soloU1 = new Foco("t4", new double[] {2, 0, 0, 0, 0}, new Posicion(0, 1), 1, 10);
        Map<String, Double> pagos = new ShapleyExacto(List.of(INCENDIO, soloU1), 0).repartir(EN_INCENDIO, INCENDIO);
        assertPagos(Map.of("u1", 8.0, "u2", -2.0), pagos, DELTA);
        // Sin las coaliciones minimales, el único grupo bloqueante es {u2}.
        assertEquals(new Estabilidad(false, 1, 2), Estabilidad.comprobar(Map.of(), pagos));
    }

    /** eq-shapley, eq-core y Propiedad 2 frente a sus definiciones aplicadas por fuerza bruta. */
    @Test
    void coincideConLasDefinicionesEnInstanciasAleatorias() {
        int estables = 0;
        int inestables = 0;
        for (int semilla = 0; semilla < 200; semilla++) {
            Random azar = new Random(semilla);
            List<Unidad> unidades = new ArrayList<>();
            for (int i = 0; i < 5; i++) {
                int[] cap = new int[Especialidad.K];
                cap[azar.nextInt(3)] = 1 + azar.nextInt(3);
                cap[azar.nextInt(3)] = 1 + azar.nextInt(3);
                unidades.add(new Unidad("u" + i, cap, new Posicion(azar.nextInt(6), azar.nextInt(6)), 1));
            }
            List<Foco> focos = new ArrayList<>();
            for (int j = 0; j < 3; j++) {
                double[] req = new double[Especialidad.K];
                req[azar.nextInt(3)] = 1 + azar.nextInt(4);
                req[azar.nextInt(3)] = 1 + azar.nextInt(4);
                focos.add(new Foco("t" + j, req, new Posicion(azar.nextInt(6), azar.nextInt(6)),
                        3 + azar.nextInt(6), 1 + azar.nextInt(10)));
            }
            Map<Foco, List<Coalicion>> minimales = minimales(unidades, focos);
            Foco t = focos.get(0);
            if (minimales.get(t).isEmpty()) {
                continue;
            }
            Coalicion c = minimales.get(t).get(azar.nextInt(minimales.get(t).size()));

            Map<String, Double> shapley = new ShapleyExacto(focos, 0).repartir(c, t);
            assertPagos(shapleyPorOrdenes(c, t, focos), shapley, DELTA);
            for (Map<String, Double> pagos : List.of(shapley, new Igualitario().repartir(c, t))) {
                boolean estable = Estabilidad.comprobar(minimales, pagos).enNucleo();
                assertEquals(enNucleoPorFuerzaBruta(unidades, focos, pagos, true), estable, "semilla " + semilla);
                List<Unidad> miembros = c.miembros().stream().map(AgenteConRol::unidad).toList();
                assertEquals(enNucleoPorFuerzaBruta(miembros, focos, pagos, false),
                        Estabilidad.enNucleoInterno(c, t, focos, 0, pagos), "semilla " + semilla);
                if (estable) {
                    assertEquals(t.w(), RepartoEstable.minimoPagoTotal(minimales), 1e-6, "semilla " + semilla);
                    estables++;
                } else {
                    inestables++;
                }
            }
        }
        assertTrue(estables > 0 && inestables > 0, estables + " estables, " + inestables + " inestables");
    }

    /** Media de las contribuciones marginales en todos los órdenes. */
    private static Map<String, Double> shapleyPorOrdenes(Coalicion c, Foco t, List<Foco> focos) {
        List<Unidad> unidades = c.miembros().stream().map(AgenteConRol::unidad).toList();
        List<List<Unidad>> ordenes = ordenes(unidades);
        Map<String, Double> pagos = new HashMap<>();
        for (List<Unidad> orden : ordenes) {
            double anterior = 0;
            for (int k = 1; k <= orden.size(); k++) {
                double actual = k == orden.size() ? t.w() : valor(orden.subList(0, k), focos);
                pagos.merge(orden.get(k - 1).id(), (actual - anterior) / ordenes.size(), Double::sum);
                anterior = actual;
            }
        }
        return pagos;
    }

    private static List<List<Unidad>> ordenes(List<Unidad> unidades) {
        if (unidades.isEmpty()) {
            return List.of(List.of());
        }
        List<List<Unidad>> resultado = new ArrayList<>();
        for (Unidad primera : unidades) {
            List<Unidad> resto = new ArrayList<>(unidades);
            resto.remove(primera);
            for (List<Unidad> orden : ordenes(resto)) {
                List<Unidad> completo = new ArrayList<>(List.of(primera));
                completo.addAll(orden);
                resultado.add(completo);
            }
        }
        return resultado;
    }

    /** {@code conTodas} indica si se comprueba también el grupo formado por todas las unidades. */
    private static boolean enNucleoPorFuerzaBruta(List<Unidad> unidades, List<Foco> focos, Map<String, Double> pagos,
            boolean conTodas) {
        int grupos = (1 << unidades.size()) - (conTodas ? 0 : 1);
        for (int mascara = 1; mascara < grupos; mascara++) {
            List<Unidad> s = new ArrayList<>();
            double recibido = 0;
            for (int i = 0; i < unidades.size(); i++) {
                if ((mascara & (1 << i)) != 0) {
                    s.add(unidades.get(i));
                    recibido += pagos.getOrDefault(unidades.get(i).id(), 0.0);
                }
            }
            if (recibido < valor(s, focos) - DELTA) {
                return false;
            }
        }
        return true;
    }

    /** v^r(S) según eq-caracteristica: mejor foco con cualquier asignación de un rol a cada unidad. */
    private static double valor(List<Unidad> s, List<Foco> focos) {
        return valor(s, new ArrayList<>(), focos);
    }

    private static double valor(List<Unidad> s, List<AgenteConRol> conRol, List<Foco> focos) {
        double mejor = 0;
        if (conRol.size() == s.size()) {
            for (Foco t : focos) {
                if (Factibilidad.esFactible(new Coalicion(conRol), t, 0)) {
                    mejor = Math.max(mejor, t.w());
                }
            }
            return mejor;
        }
        Unidad u = s.get(conRol.size());
        for (Especialidad e : u.roles()) {
            conRol.add(new AgenteConRol(u, e));
            mejor = Math.max(mejor, valor(s, conRol, focos));
            conRol.remove(conRol.size() - 1);
        }
        return mejor;
    }
}
