package rescate.csg;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

class VorazTest {

    private static final Posicion ORIGEN = new Posicion(0, 0);

    private static Unidad sanitario(String id, int capacidad, int x) {
        return new Unidad(id, new int[] {capacidad, 0, 0, 0, 0}, new Posicion(x, 0), 1);
    }

    private static Foco foco(String id, double requisito, double w) {
        return new Foco(id, new double[] {requisito, 0, 0, 0, 0}, ORIGEN, 10, w);
    }

    private static Coalicion coalicion(Unidad... unidades) {
        return new Coalicion(List.of(unidades).stream()
                .map(u -> new AgenteConRol(u, Especialidad.SANITARIA)).toList());
    }

    private static Map<Foco, Coalicion> formar(List<Unidad> libres, Foco... focos) {
        Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
        for (Foco f : focos) {
            minimales.put(f, Factibilidad.coalicionesMinimales(libres, f, 0));
        }
        return new Voraz().formar(minimales);
    }

    @Test
    void resuelveElEjemploDeLaMemoria() {
        List<Unidad> libres = List.of(
                new Unidad("u1", new int[] {2, 0, 0, 0, 0}, new Posicion(0, 1), 1),
                new Unidad("u2", new int[] {1, 3, 0, 0, 0}, new Posicion(2, 1), 1),
                new Unidad("u3", new int[] {2, 0, 0, 0, 0}, new Posicion(9, 7), 1),
                new Unidad("u4", new int[] {0, 0, 2, 0, 0}, new Posicion(8, 9), 1),
                new Unidad("u5", new int[] {0, 0, 0, 3, 0}, new Posicion(9, 8), 1));
        Foco incendio = new Foco("t1", new double[] {1, 2, 0, 0, 0}, new Posicion(1, 1), 3, 6);
        Foco derrumbe = new Foco("t2", new double[] {1, 0, 1, 2, 0}, new Posicion(9, 9), 4, 8);
        assertEquals(Map.of(
                incendio, new Coalicion(List.of(
                        new AgenteConRol(libres.get(0), Especialidad.SANITARIA),
                        new AgenteConRol(libres.get(1), Especialidad.EXTINCION))),
                derrumbe, new Coalicion(List.of(
                        new AgenteConRol(libres.get(2), Especialidad.SANITARIA),
                        new AgenteConRol(libres.get(3), Especialidad.CANINA),
                        new AgenteConRol(libres.get(4), Especialidad.EXCARCELACION)))),
                formar(libres, incendio, derrumbe));
    }

    @Test
    void atiendePrimeroElFocoDeMayorValorYNoRepiteUnidades() {
        Unidad u1 = sanitario("u1", 2, 0);
        Foco menor = foco("t1", 2, 3);
        Foco mayor = foco("t2", 2, 7);
        assertEquals(Map.of(mayor, coalicion(u1)), formar(List.of(u1), menor, mayor));
    }

    @Test
    void prefiereMenosMiembrosYDespuesLaQueAntesLlega() {
        Unidad u1 = sanitario("u1", 1, 0);
        Unidad u2 = sanitario("u2", 1, 0);
        Unidad lejana = sanitario("u3", 2, 5);
        Unidad cercana = sanitario("u4", 2, 3);
        Foco t = foco("t1", 2, 1);
        assertEquals(Map.of(t, coalicion(cercana)), formar(List.of(u1, u2, lejana, cercana), t));
    }

    @Test
    void unFocoSinCoalicionFactibleQuedaSinAsignar() {
        assertEquals(Map.of(), formar(List.of(sanitario("u1", 1, 0)), foco("t1", 2, 1)));
    }
}
