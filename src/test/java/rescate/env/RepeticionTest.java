package rescate.env;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.Map;

import org.junit.jupiter.api.Test;

import jason.asSyntax.ASSyntax;
import jason.asSyntax.parser.ParseException;
import rescate.env.Repeticion.Fase;

class RepeticionTest {

    private final Repeticion repeticion = new Repeticion(Map.of("estrategia", "voraz"), 1, 1);

    private void anotar(String... sucesos) throws ParseException {
        for (String suceso : sucesos) {
            repeticion.anotar(ASSyntax.parseLiteral(suceso));
        }
    }

    @Test
    void laFaseAvanzaConLoAnotado() throws ParseException {
        assertEquals(Fase.PREPARADA, repeticion.fase());
        anotar("unidad(u1, [4, 0, 0, 0, 1], 2, 3, 1)");
        assertEquals(Fase.OBSERVANDO, repeticion.fase());
        anotar("foco_activo(t1)", "ronda(1, 0)", "cierre(t1, 0)");
        assertEquals(Fase.CERRADA, repeticion.fase());
        anotar("foco(t1, [1, 0, 0, 0, 0], 5, 3, 9, 6, caducado)");
        assertEquals(Fase.COMPLETA, repeticion.fase());
    }

    @Test
    void movimientosYAveriasSonDelInstanteSiguiente() throws ParseException {
        anotar("unidad(u1, [4, 0, 0, 0, 1], 2, 3, 1)", "unidad(u1, [4, 0, 0, 0, 1], 3, 3, 1)", "instante(1)",
                "averiada(u1)", "instante(2)");
        String datos = repeticion.datos();
        String instantes = datos.substring(datos.indexOf("\"instantes\""));
        int enUno = instantes.indexOf("{\"u1\":[3.0,3.0]}");
        // La posición inicial es la del instante 0 y, una vez averiada, se queda donde estaba.
        assertTrue(instantes.indexOf("{\"u1\":[2.0,3.0]}") < enUno);
        int enDos = instantes.indexOf("{\"u1\":[3.0,3.0]}", enUno + 1);
        assertTrue(enUno < enDos);
        assertTrue(instantes.contains("averia"));
        assertEquals(3, instantes.split("\"posiciones\"", -1).length - 1);
    }

    @Test
    void rechazaSucesosDesordenadosODesconocidos() throws ParseException {
        assertThrows(IllegalArgumentException.class, () -> anotar("instante(2)"));
        assertThrows(IllegalArgumentException.class, () -> anotar("ronda(1, 1)"));
        assertThrows(IllegalArgumentException.class, () -> anotar("cierre(t1, 3)"));
        assertThrows(IllegalArgumentException.class, () -> anotar("otro(1)"));
        assertThrows(IllegalArgumentException.class, () -> anotar("foco(t1, [1], 5, 3, 9, 6, asignado)"));
    }

    @Test
    void ignoraLoPosteriorAlUltimoCierre() throws ParseException {
        anotar("cierre(t1, 0)");
        String antes = repeticion.datos();
        anotar("instante(1)");
        assertEquals(antes, repeticion.datos());
    }

    @Test
    void laPaginaContieneLosDatos() throws Exception {
        assertThrows(IllegalStateException.class, () -> repeticion.html(""));
        anotar("cierre(t1, 0)", "foco(t1, [1, 0, 0, 0, 0], 5, 3, 9, 6, resuelto)");
        String html = repeticion.html("");
        assertTrue(html.contains("\n" + repeticion.datos() + ",\n"));
        assertFalse(html.contains("/*DATOS*/"));
    }

    @Test
    void laPaginaAcumulaEjecucionesSinRepetirConfiguracion() throws Exception {
        anotar("cierre(t1, 0)", "foco(t1, [1, 0, 0, 0, 0], 5, 3, 9, 6, resuelto)");
        Repeticion otra = new Repeticion(Map.of("estrategia", "idp"), 1, 0);
        String pagina = repeticion.html(otra.html(""));
        assertTrue(pagina.contains(otra.datos()));
        assertTrue(pagina.contains(repeticion.datos()));
        // Volver a grabar la misma configuración sustituye la ejecución que había.
        assertEquals(pagina, repeticion.html(pagina));
    }
}
