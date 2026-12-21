package rescate.env;

import java.util.Map;
import java.util.Properties;
import java.util.TreeMap;

import cartago.Artifact;
import jason.asSyntax.Atom;

/**
 * Publica la configuración de la ejecución, leída de las propiedades del sistema {@code rescate.*}
 * que la tarea {@code run} de Gradle reenvía desde los parámetros {@code -P...}.
 */
public class Configuracion extends Artifact {

    /**
     * Estrategias de formación válidas y la variante a la que pertenece cada una. Ordenadas por nombre
     * para que el mensaje de error sea el mismo en todas las ejecuciones.
     */
    private static final Map<String, String> VARIANTE_DE_ESTRATEGIA = new TreeMap<>(Map.of(
            "exhaustiva", "centralizada",
            "idp", "centralizada",
            "ip_anytime", "centralizada",
            "voraz", "centralizada",
            "aleatoria", "centralizada",
            "contract_net", "descentralizada"));

    /** Configuración validada de una ejecución. */
    public record Parametros(String estrategia, String variante, int semilla, int unidades, int focos) {}

    void init() {
        try {
            Parametros p = leer(System.getProperties());
            defineObsProperty("estrategia", new Atom(p.estrategia()));
            defineObsProperty("variante", new Atom(p.variante()));
            defineObsProperty("semilla", p.semilla());
            defineObsProperty("unidades", p.unidades());
            defineObsProperty("focos", p.focos());
        } catch (IllegalArgumentException e) {
            defineObsProperty("error_config", e.getMessage());
        }
    }

    /**
     * Valida las propiedades {@code rescate.*} y deduce la variante de la estrategia. Los parámetros
     * ausentes toman su valor por defecto; un valor presente pero no válido no se sustituye.
     *
     * @throws IllegalArgumentException si algún valor no es válido, con un mensaje que lo describe
     */
    public static Parametros leer(Properties propiedades) {
        String estrategia = propiedades.getProperty("rescate.estrategia", "voraz");
        String variante = VARIANTE_DE_ESTRATEGIA.get(estrategia);
        if (variante == null) {
            throw new IllegalArgumentException("estrategia desconocida: " + estrategia
                    + "; válidas: " + VARIANTE_DE_ESTRATEGIA.keySet());
        }
        int semilla = leerEntero(propiedades, "semilla", 1, Integer.MIN_VALUE);
        int unidades = leerEntero(propiedades, "unidades", 8, 1);
        int focos = leerEntero(propiedades, "focos", 3, 1);
        return new Parametros(estrategia, variante, semilla, unidades, focos);
    }

    private static int leerEntero(Properties propiedades, String nombre, int porDefecto, int minimo) {
        String texto = propiedades.getProperty("rescate." + nombre);
        if (texto == null) {
            return porDefecto;
        }
        int valor;
        try {
            valor = Integer.parseInt(texto.trim());
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException(nombre + " no es un entero: " + texto);
        }
        if (valor < minimo) {
            throw new IllegalArgumentException(nombre + " debe ser >= " + minimo + ": " + valor);
        }
        return valor;
    }
}
