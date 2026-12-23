package rescate.env;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import jason.asSyntax.ASSyntax;
import jason.asSyntax.parser.ParseException;

class MetricasTest {

    private final Metricas metricas = new Metricas();

    private void registrar(String... eventos) throws ParseException {
        for (String e : eventos) {
            metricas.registrar(ASSyntax.parseLiteral(e));
        }
    }

    @Test
    void soloLosFocosResueltosAportanValor() throws ParseException {
        registrar("foco_cerrado(resuelto, 6)", "foco_cerrado(caducado, 9)", "foco_cerrado(resuelto, 2.5)");
        assertEquals(8.5, metricas.valores().get(Metricas.VALOR_TOTAL));
        assertEquals(2, metricas.valores().get(Metricas.FOCOS_RESUELTOS));
        assertEquals(1, metricas.valores().get(Metricas.FOCOS_CADUCADOS));
    }

    @Test
    void acumulaMensajesYTiemposPorSeparado() throws ParseException {
        registrar("mensaje", "tiempos(10, 0.5)", "mensaje", "tiempos(5, 0.25)");
        assertEquals(2, metricas.valores().get(Metricas.MENSAJES));
        assertEquals(15, metricas.valores().get(Metricas.MS_ENUMERACION));
        assertEquals(0.75, metricas.valores().get(Metricas.MS_BUSQUEDA));
    }

    @ParameterizedTest
    @ValueSource(strings = {"otro", "mensaje(1)", "foco_cerrado(pendiente, 3)", "foco_cerrado(resuelto, x)",
            "tiempos(1, x)"})
    void unEventoNoValidoSeRechazaSinCambiarLasMetricas(String evento) {
        assertThrows(IllegalArgumentException.class, () -> registrar(evento));
        assertEquals(new Metricas().valores(), metricas.valores());
    }

    @Test
    void elCsvLlevaLaConfiguracionYDespuesLasMetricas(@TempDir Path dir) throws IOException, ParseException {
        Map<String, Object> configuracion = new LinkedHashMap<>();
        configuracion.put("estrategia", "voraz");
        configuracion.put("semilla", 7);
        Path fichero = dir.resolve("resultados/ejecucion.csv");
        registrar("mensaje", "tiempos(12.5, 0.5)", "foco_cerrado(resuelto, 6)");
        metricas.exportar(fichero, configuracion);
        assertEquals("""
                estrategia,semilla,valor_total,focos_resueltos,focos_caducados,mensajes,ms_enumeracion,ms_busqueda
                voraz,7,6.0,1.0,0.0,1.0,12.5,0.5
                """, Files.readString(fichero));
    }
}
