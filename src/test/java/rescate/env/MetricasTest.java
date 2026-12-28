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
            metricas.registrar(ASSyntax.parseLiteral(e), "u1", 0);
        }
    }

    @Test
    void soloLosFocosResueltosAportanValor() throws ParseException {
        registrar("foco_cerrado(resuelto, 6)", "foco_cerrado(caducado, 9)", "foco_cerrado(resuelto, 2.5)");
        assertEquals(8.5, metricas.valores().get(Metricas.VALOR_TOTAL));
        assertEquals(17.5, metricas.valores().get(Metricas.VALOR_FOCOS));
        assertEquals(2, metricas.valores().get(Metricas.FOCOS_RESUELTOS));
        assertEquals(1, metricas.valores().get(Metricas.FOCOS_CADUCADOS));
    }

    @Test
    void acumulaMensajesYTiemposYConservaLaMayorMemoria() throws ParseException {
        registrar("mensaje(12)", "computo(10, [solucion(0.25, 4, 4)], 0.5, 800)", "mensaje(30)", "computo(5, [solucion(0.125, 4, 4)], 0.25, 300)");
        assertEquals(2, metricas.valores().get(Metricas.MENSAJES));
        assertEquals(42, metricas.valores().get(Metricas.BYTES_MENSAJES));
        assertEquals(15, metricas.valores().get(Metricas.MS_ENUMERACION));
        assertEquals(0.375, metricas.valores().get(Metricas.MS_PRIMERA_SOLUCION));
        assertEquals(0.75, metricas.valores().get(Metricas.MS_BUSQUEDA));
        assertEquals(800, metricas.valores().get(Metricas.BYTES_BUSQUEDA_MAXIMO));
    }

    @Test
    void elCsvDePerfilesLlevaUnaFilaPorSolucion(@TempDir Path dir) throws IOException, ParseException {
        Path fichero = dir.resolve("perfiles/prueba.csv");
        metricas.registrar(ASSyntax.parseLiteral("computo(1, [solucion(0.5, 6, 6)], 0.5, 0)"), "centro", 5);
        metricas.registrar(ASSyntax.parseLiteral("computo(1, [solucion(0.25, 5, 12), solucion(2, 10, 11)], 4, 0)"), "centro", 0);
        metricas.exportarPerfiles(fichero, "prueba", Map.of("estrategia", "ip_anytime", "semilla", 7));
        assertEquals("""
                ejecucion_id,semilla,estrategia,tiempo_ciclo,agente,formacion,ms,valor,cota,ms_busqueda
                prueba,7,ip_anytime,0.0,centro,1,0.25,5.0,12.0,4.0
                prueba,7,ip_anytime,0.0,centro,1,2.0,10.0,11.0,4.0
                prueba,7,ip_anytime,5.0,centro,2,0.5,6.0,6.0,0.5
                """, Files.readString(fichero));
    }

    @Test
    void acumulaLaEstabilidadYConservaElMayorIncentivo() throws ParseException {
        registrar("estabilidad(false, true, 3, 2.5)", "ronda_cerrada", "estabilidad(true, true, 0, 0)",
                "ronda_cerrada", "ronda_cerrada");
        assertEquals(3, metricas.valores().get(Metricas.RONDAS));
        assertEquals(2, metricas.valores().get(Metricas.RONDAS_CON_REPARTO));
        assertEquals(1, metricas.valores().get(Metricas.RONDAS_EN_NUCLEO));
        assertEquals(2, metricas.valores().get(Metricas.RONDAS_CON_NUCLEO_NO_VACIO));
        assertEquals(3, metricas.valores().get(Metricas.UNIDADES_CON_INCENTIVO));
        assertEquals(2.5, metricas.valores().get(Metricas.INCENTIVO_MAXIMO));
    }

    @Test
    void acumulaLasMedidasDeCadaReparto() throws ParseException {
        registrar("estabilidad_interna(true)", "estabilidad_interna(false)", "estabilidad_interna(true)");
        assertEquals(2, metricas.valores().get(Metricas.REPARTOS_EN_NUCLEO_INTERNO));
        registrar("gini(0.25)", "gini(0.5)", "pago_negativo", "error_shapley(0.125)", "error_shapley(0.25)");
        assertEquals(0.75, metricas.valores().get(Metricas.SUMA_GINI));
        assertEquals(1, metricas.valores().get(Metricas.REPARTOS_CON_PAGO_NEGATIVO));
        assertEquals(0.375, metricas.valores().get(Metricas.SUMA_ERROR_SHAPLEY));
    }

    @Test
    void elRatioSoloCuentaLasRondasConOptimoConocidoYMayorQueCero() throws ParseException {
        registrar("optimo_ronda(3, 4)", "optimo_ronda(0, 5)", "optimo_ronda(7, 7)", "optimo_ronda(0, 0)", "optimo_no_calculado");
        assertEquals(1.75, metricas.valores().get(Metricas.SUMA_RATIO_OPTIMO));
        assertEquals(3, metricas.valores().get(Metricas.RONDAS_CON_OPTIMO));
        assertEquals(1, metricas.valores().get(Metricas.RONDAS_SIN_OPTIMO));
    }

    @ParameterizedTest
    @ValueSource(strings = {"otro", "mensaje", "mensaje(x)", "optimo_ronda(6, 5)", "optimo_ronda(-1, 5)",
            "foco_cerrado(pendiente, 3)", "foco_cerrado(resuelto, x)", "computo(1, [solucion(1, 1, 1)], 1, x)", "computo(1, 1, 1, 1)", "computo(1, [], 1, 1)",
            "computo(1, [solucion(1, 1)], 1, 1)", "estabilidad(true, quizas, 1, 1)", "estabilidad_interna(1)"})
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
        registrar("mensaje(20)", "computo(12.5, [solucion(0.25, 6, 6)], 0.5, 640)", "foco_cerrado(resuelto, 6)", "obligacion_incumplida");
        metricas.exportar(fichero, configuracion);
        assertEquals("""
                estrategia,semilla,valor_total,valor_focos,focos_resueltos,focos_caducados,mensajes,bytes_mensajes,ms_enumeracion,\
                ms_primera_solucion,ms_busqueda,bytes_busqueda_maximo,\
                rondas,rondas_con_optimo,rondas_sin_optimo,suma_ratio_optimo,\
                rondas_con_reparto,rondas_en_nucleo,rondas_con_nucleo_no_vacio,unidades_con_incentivo,incentivo_maximo,\
                repartos_en_nucleo_interno,suma_gini,repartos_con_pago_negativo,suma_error_shapley,obligaciones_incumplidas
                voraz,7,6.0,6.0,1.0,0.0,1.0,20.0,12.5,0.25,0.5,640.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,1.0
                """, Files.readString(fichero));
    }

    @Test
    void elCsvDeEventosLlevaLoQueAportaCadaUnoEnOrdenDeInstante(@TempDir Path dir) throws IOException, ParseException {
        Map<String, Object> configuracion = new LinkedHashMap<>();
        configuracion.put("estrategia", "voraz");
        configuracion.put("semilla", 7);
        configuracion.put("unidades", 8);
        Path fichero = dir.resolve("eventos/prueba.csv");
        metricas.registrar(ASSyntax.parseLiteral("foco_cerrado(resuelto, 6)"), "lanzador", 9);
        metricas.registrar(ASSyntax.parseLiteral("mensaje(20)"), "u1", 0);
        // Una aportación de 0 también es una medida, pero una ronda sin nada que atender no lo es.
        metricas.registrar(ASSyntax.parseLiteral("estabilidad_interna(false)"), "lanzador", 9);
        metricas.registrar(ASSyntax.parseLiteral("optimo_ronda(0, 0)"), "lanzador", 0);
        metricas.exportarEventos(fichero, "prueba", configuracion);
        assertEquals("""
                ejecucion_id,semilla,configuracion,tiempo_ciclo,agente,evento,metrica,valor
                prueba,7,estrategia=voraz;unidades=8,0.0,u1,mensaje,mensajes,1.0
                prueba,7,estrategia=voraz;unidades=8,0.0,u1,mensaje,bytes_mensajes,20.0
                prueba,7,estrategia=voraz;unidades=8,9.0,lanzador,foco_cerrado,valor_focos,6.0
                prueba,7,estrategia=voraz;unidades=8,9.0,lanzador,foco_cerrado,focos_resueltos,1.0
                prueba,7,estrategia=voraz;unidades=8,9.0,lanzador,foco_cerrado,valor_total,6.0
                prueba,7,estrategia=voraz;unidades=8,9.0,lanzador,estabilidad_interna,repartos_en_nucleo_interno,0.0
                """, Files.readString(fichero));
    }
}
