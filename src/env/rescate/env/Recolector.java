package rescate.env;

import java.io.IOException;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;

import cartago.Artifact;
import cartago.OPERATION;
import cartago.OpFeedbackParam;
import jason.asSyntax.ASSyntax;
import jason.asSyntax.parser.ParseException;

/**
 * Recolector de las métricas de una ejecución. Solo publica {@code rondas(N)}, el número de rondas cerradas, porque es
 * la única a cuyos cambios se reacciona; las demás se leen con {@link #consultar}. Al terminar exporta un CSV con los
 * totales, otro con lo que ha aportado cada evento y otro con el perfil <em>anytime</em> de cada formación de
 * coaliciones.
 */
public class Recolector extends Artifact {

    private final Metricas metricas = new Metricas();
    /** Parámetros que identifican la ejecución, en el orden de las primeras columnas del CSV. */
    private final Map<String, Object> configuracion = new LinkedHashMap<>();

    void init(String estrategia, String reparto, int permutaciones, String heterogeneidad, int semilla, int unidades, int focos,
            double fallos, double holgura) {
        configuracion.put("estrategia", estrategia);
        configuracion.put("reparto", reparto);
        configuracion.put("permutaciones", permutaciones);
        configuracion.put("heterogeneidad", heterogeneidad);
        configuracion.put("semilla", semilla);
        configuracion.put("unidades", unidades);
        configuracion.put("focos", focos);
        configuracion.put("fallos", fallos);
        configuracion.put("holgura", holgura);
        defineObsProperty(Metricas.RONDAS, metricas.valores().get(Metricas.RONDAS));
    }

    /**
     * Acumula un evento de los que admite {@link Metricas#registrar}, que corresponde al instante {@code tau}, a
     * nombre del agente que lo registra. Falla si no es válido.
     */
    @OPERATION
    void registrar(Object evento, double tau) {
        try {
            // JaCa entrega los átomos como String, así que se interpreta el texto del término.
            metricas.registrar(ASSyntax.parseLiteral(evento.toString()), getCurrentOpAgentId().getAgentName(), tau);
        } catch (ParseException | IllegalArgumentException e) {
            failed("evento no válido: " + evento + ": " + e.getMessage());
        }
        // Actualizarla sin que cambie también sería un evento para quien observa el recolector.
        Double rondas = metricas.valores().get(Metricas.RONDAS);
        if (!rondas.equals(getObsProperty(Metricas.RONDAS).getValue())) {
            getObsProperty(Metricas.RONDAS).updateValue(rondas);
        }
    }

    /** Devuelve el valor acumulado de una métrica. Falla si no existe. */
    @OPERATION
    void consultar(String metrica, OpFeedbackParam<Double> valor) {
        Double acumulado = metricas.valores().get(metrica);
        if (acumulado == null) {
            failed("métrica desconocida: " + metrica);
        }
        valor.set(acumulado);
    }

    /**
     * Escribe en {@code fichero} el CSV con los totales de la ejecución ({@link Metricas#exportar}) y, con el mismo
     * nombre, el de sus eventos ({@link Metricas#exportarEventos}) en el subdirectorio {@code eventos} y el de sus
     * perfiles ({@link Metricas#exportarPerfiles}) en {@code perfiles}. El nombre sin extensión identifica la ejecución. Falla si no se pueden escribir.
     */
    @OPERATION
    void exportar(String fichero) {
        try {
            Path totales = Path.of(fichero);
            String nombre = totales.getFileName().toString();
            metricas.exportar(totales, configuracion);
            String ejecucion = nombre.replaceFirst("\\.csv$", "");
            metricas.exportarEventos(totales.resolveSibling("eventos").resolve(nombre), ejecucion, configuracion);
            metricas.exportarPerfiles(totales.resolveSibling("perfiles").resolve(nombre), ejecucion, configuracion);
        } catch (IOException e) {
            failed("no se ha podido escribir " + fichero + ": " + e);
        }
    }
}
