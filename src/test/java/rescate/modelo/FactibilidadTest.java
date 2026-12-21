package rescate.modelo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static rescate.modelo.Especialidad.CANINA;
import static rescate.modelo.Especialidad.EXCARCELACION;
import static rescate.modelo.Especialidad.EXTINCION;
import static rescate.modelo.Especialidad.SANITARIA;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Random;
import java.util.Set;

import org.junit.jupiter.api.Test;

/** Comprueba la factibilidad con el ejemplo del Capítulo I de la memoria (velocidad 1, tau = 0). */
class FactibilidadTest {

    private static final Unidad U1 = new Unidad("u1", new int[] {2, 0, 0, 0, 0}, new Posicion(0, 1), 1);
    private static final Unidad U2 = new Unidad("u2", new int[] {1, 3, 0, 0, 0}, new Posicion(2, 1), 1);
    private static final Unidad U3 = new Unidad("u3", new int[] {2, 0, 0, 0, 0}, new Posicion(9, 7), 1);
    private static final Unidad U4 = new Unidad("u4", new int[] {0, 0, 2, 0, 0}, new Posicion(8, 9), 1);
    private static final Unidad U5 = new Unidad("u5", new int[] {0, 0, 0, 3, 0}, new Posicion(9, 8), 1);
    private static final List<Unidad> UNIDADES = List.of(U1, U2, U3, U4, U5);

    private static final Foco INCENDIO = new Foco("t1", new double[] {1, 2, 0, 0, 0}, new Posicion(1, 1), 3, 6);
    private static final Foco DERRUMBE = new Foco("t2", new double[] {1, 0, 1, 2, 0}, new Posicion(9, 9), 4, 8);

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

    @Test
    void minimalesDelIncendio() {
        assertEquals(List.of(coalicion(con(U1, SANITARIA), con(U2, EXTINCION))),
                Factibilidad.coalicionesMinimales(UNIDADES, INCENDIO, 0));
    }

    @Test
    void minimalesDelDerrumbe() {
        assertEquals(List.of(coalicion(con(U3, SANITARIA), con(U4, CANINA), con(U5, EXCARCELACION))),
                Factibilidad.coalicionesMinimales(UNIDADES, DERRUMBE, 0));
    }

    @Test
    void descartaCoalicionesConUnMiembroQueSobra() {
        Posicion p = new Posicion(0, 0);
        Unidad a = new Unidad("a", new int[] {1, 0, 0, 0, 0}, p, 1);
        Unidad b = new Unidad("b", new int[] {5, 0, 0, 0, 0}, p, 1);
        Unidad c = new Unidad("c", new int[] {4, 0, 0, 0, 0}, p, 1);
        Foco t = new Foco("t", new double[] {5, 0, 0, 0, 0}, p, 1, 1);
        // {a, b} cubre el requisito, pero a sobra.
        assertEquals(Set.of(coalicion(con(b, SANITARIA)), coalicion(con(a, SANITARIA), con(c, SANITARIA))),
                Set.copyOf(Factibilidad.coalicionesMinimales(List.of(a, b, c), t, 0)));
    }

    /** Propiedad 1: la enumeración coincide con la definición de minimal aplicada por fuerza bruta. */
    @Test
    void coincideConLaDefinicionDeMinimalEnInstanciasAleatorias() {
        for (int semilla = 0; semilla < 300; semilla++) {
            Random azar = new Random(semilla);
            List<Unidad> unidades = new ArrayList<>();
            for (int i = 0; i < 6; i++) {
                int[] cap = new int[Especialidad.K];
                for (int e = 0; e < cap.length; e++) {
                    cap[e] = azar.nextInt(3) == 0 ? 1 + azar.nextInt(3) : 0;
                }
                unidades.add(new Unidad("u" + i, cap, new Posicion(azar.nextInt(10), azar.nextInt(10)),
                        1 + azar.nextInt(2)));
            }
            double[] req = new double[Especialidad.K];
            req[azar.nextInt(req.length)] = 1 + azar.nextInt(4);
            int otra = azar.nextInt(req.length);
            req[otra] = Math.max(req[otra], azar.nextInt(4));
            Foco t = new Foco("t", req, new Posicion(azar.nextInt(10), azar.nextInt(10)), 4 + azar.nextInt(8), 1);

            List<Coalicion> obtenidas = Factibilidad.coalicionesMinimales(unidades, t, 0);
            assertEquals(Set.copyOf(obtenidas).size(), obtenidas.size(), "repetidas con semilla " + semilla);
            assertEquals(minimalesPorFuerzaBruta(unidades, t), Set.copyOf(obtenidas), "semilla " + semilla);
        }
    }

    private static Set<Coalicion> minimalesPorFuerzaBruta(List<Unidad> unidades, Foco t) {
        Set<Coalicion> minimales = new HashSet<>();
        for (List<AgenteConRol> miembros : asignaciones(unidades, 0)) {
            if (!miembros.isEmpty() && Factibilidad.esFactible(new Coalicion(miembros), t, 0)
                    && ningunSubconjuntoPropioEsFactible(miembros, t)) {
                minimales.add(new Coalicion(miembros));
            }
        }
        return minimales;
    }

    /** Todas las formas de elegir para cada unidad ningún rol o uno de los suyos. */
    private static List<List<AgenteConRol>> asignaciones(List<Unidad> unidades, int i) {
        if (i == unidades.size()) {
            return List.of(List.of());
        }
        List<List<AgenteConRol>> resultado = new ArrayList<>();
        for (List<AgenteConRol> resto : asignaciones(unidades, i + 1)) {
            resultado.add(resto);
            for (Especialidad e : unidades.get(i).roles()) {
                List<AgenteConRol> con = new ArrayList<>(resto);
                con.add(new AgenteConRol(unidades.get(i), e));
                resultado.add(con);
            }
        }
        return resultado;
    }

    private static boolean ningunSubconjuntoPropioEsFactible(List<AgenteConRol> miembros, Foco t) {
        for (int mascara = 1; mascara < (1 << miembros.size()) - 1; mascara++) {
            List<AgenteConRol> sub = new ArrayList<>();
            for (int j = 0; j < miembros.size(); j++) {
                if ((mascara & (1 << j)) != 0) {
                    sub.add(miembros.get(j));
                }
            }
            if (Factibilidad.esFactible(new Coalicion(sub), t, 0)) {
                return false;
            }
        }
        return true;
    }
}
