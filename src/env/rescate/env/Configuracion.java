package rescate.env;

import java.util.List;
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
            "idp_foco_a_foco", "centralizada",
            "ip_anytime_foco_a_foco", "centralizada",
            "idp_adaptado", "centralizada",
            "ip_anytime_adaptado", "centralizada",
            "voraz", "centralizada",
            "aleatoria", "centralizada",
            "contract_net", "descentralizada"));

    /** Criterios de reparto válidos. */
    private static final List<String> REPARTOS =
            List.of("igualitario", "proporcional", "shapley", "shapley_aproximado");

    /** Unidades con varios roles posibles o con uno solo. */
    private static final List<String> HETEROGENEIDADES = List.of("polivalentes", "especializadas");

    /** Configuración validada de una ejecución. */
    public record Parametros(String estrategia, String variante, String reparto, int permutaciones,
            String heterogeneidad, int semilla, int unidades, int focos, double fallos, double holgura,
            boolean grabar) {}

    void init() {
        try {
            Parametros p = leer(System.getProperties());
            defineObsProperty("estrategia", new Atom(p.estrategia()));
            defineObsProperty("variante", new Atom(p.variante()));
            defineObsProperty("reparto", new Atom(p.reparto()));
            defineObsProperty("permutaciones", p.permutaciones());
            defineObsProperty("heterogeneidad", new Atom(p.heterogeneidad()));
            defineObsProperty("semilla", p.semilla());
            defineObsProperty("unidades", p.unidades());
            defineObsProperty("focos", p.focos());
            defineObsProperty("fallos", p.fallos());
            defineObsProperty("holgura", p.holgura());
            defineObsProperty("grabar", p.grabar());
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
        String reparto = leerOpcion(propiedades, "reparto", REPARTOS);
        int permutaciones = leerEntero(propiedades, "permutaciones", 1000, 1);
        String heterogeneidad = leerOpcion(propiedades, "heterogeneidad", HETEROGENEIDADES);
        int semilla = leerEntero(propiedades, "semilla", 1, Integer.MIN_VALUE);
        int unidades = leerEntero(propiedades, "unidades", 8, 1);
        int focos = leerEntero(propiedades, "focos", 3, 1);
        double fallos = leerNumero(propiedades, "fallos", "0");
        if (!(fallos >= 0 && fallos <= 1)) {
            throw new IllegalArgumentException("fallos debe estar entre 0 y 1: " + fallos);
        }
        double holgura = leerNumero(propiedades, "holgura", "1");
        if (!(holgura > 0 && Double.isFinite(holgura))) {
            throw new IllegalArgumentException("holgura debe ser un número mayor que 0: " + holgura);
        }
        boolean grabar = leerOpcion(propiedades, "grabar", List.of("false", "true")).equals("true");
        return new Parametros(estrategia, variante, reparto, permutaciones, heterogeneidad, semilla, unidades, focos,
                fallos, holgura, grabar);
    }

    /** Lee una de las opciones {@code validas}; la primera es el valor por defecto. */
    private static String leerOpcion(Properties propiedades, String nombre, List<String> validas) {
        String valor = propiedades.getProperty("rescate." + nombre, validas.get(0));
        if (!validas.contains(valor)) {
            throw new IllegalArgumentException(nombre + " no válido: " + valor + "; válidos: " + validas);
        }
        return valor;
    }

    private static double leerNumero(Properties propiedades, String nombre, String porDefecto) {
        String texto = propiedades.getProperty("rescate." + nombre, porDefecto);
        try {
            return Double.parseDouble(texto.trim());
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException(nombre + " no es un número: " + texto);
        }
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
