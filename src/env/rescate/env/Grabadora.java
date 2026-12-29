package rescate.env;

import java.io.IOException;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.Map;

import cartago.Artifact;
import cartago.OPERATION;
import cartago.OpFeedbackParam;
import jason.asSyntax.ASSyntax;
import jason.asSyntax.Atom;
import jason.asSyntax.parser.ParseException;

/**
 * Grabadora de la repetición visual, que solo existe con {@code grabar=true}. Acumula en una {@link Repeticion} los
 * sucesos que anota el agente observador y al terminar la escribe como página HTML.
 */
public class Grabadora extends Artifact {

    private Repeticion repeticion;

    /** Publica {@code grabacion(Fase)}, con la {@link Repeticion.Fase} actual. */
    void init(String estrategia, String reparto, int permutaciones, String heterogeneidad, int semilla, int unidades,
            int focos, double fallos, double holgura) {
        Map<String, Object> configuracion = new LinkedHashMap<>();
        configuracion.put("estrategia", estrategia);
        configuracion.put("reparto", reparto);
        configuracion.put("permutaciones", permutaciones);
        configuracion.put("heterogeneidad", heterogeneidad);
        configuracion.put("semilla", semilla);
        configuracion.put("unidades", unidades);
        configuracion.put("focos", focos);
        configuracion.put("fallos", fallos);
        configuracion.put("holgura", holgura);
        repeticion = new Repeticion(configuracion, unidades, focos);
        defineObsProperty("grabacion", fase());
    }

    /** Anota un suceso de los que admite {@link Repeticion#anotar}. Falla si no es válido o llega desordenado. */
    @OPERATION
    void anotar(Object suceso) {
        try {
            // JaCa entrega los átomos como String, así que se interpreta el texto del término.
            repeticion.anotar(ASSyntax.parseLiteral(suceso.toString()));
        } catch (ParseException | IllegalArgumentException e) {
            failed("suceso no válido: " + suceso + ": " + e.getMessage());
        }
        if (!fase().equals(getObsProperty("grabacion").getValue())) {
            getObsProperty("grabacion").updateValue(fase());
        }
    }

    /**
     * Escribe la página en el subdirectorio {@code repeticiones} del CSV de la ejecución, con su mismo nombre, y
     * devuelve su ruta. Falla si no se puede escribir.
     */
    @OPERATION
    void escribirRepeticion(String csv, OpFeedbackParam<String> ruta) {
        Path totales = Path.of(csv);
        String nombre = totales.getFileName().toString().replaceFirst("\\.csv$", "");
        Path fichero = totales.resolveSibling("repeticiones").resolve(nombre + ".html");
        try {
            Metricas.escribir(fichero, repeticion.html());
        } catch (IOException e) {
            failed("no se ha podido escribir " + fichero + ": " + e);
        }
        ruta.set(fichero.toString());
    }

    private Atom fase() {
        return new Atom(repeticion.fase().name().toLowerCase());
    }
}
