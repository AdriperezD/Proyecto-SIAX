package rescate.env;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.stream.Collectors;

import jason.NoValueException;
import jason.asSyntax.Literal;
import jason.asSyntax.NumberTerm;

/**
 * Métricas acumuladas de una ejecución. Todas empiezan en 0 y cada evento registrado se suma a las que
 * le corresponden, salvo las que son un máximo, que conservan el mayor valor registrado.
 */
public final class Metricas {

    public static final String VALOR_TOTAL = "valor_total";
    public static final String FOCOS_RESUELTOS = "focos_resueltos";
    public static final String FOCOS_CADUCADOS = "focos_caducados";
    public static final String MENSAJES = "mensajes";
    /** Suma de los tamaños de los mensajes: los bytes de su contenido, sin performativa, emisor ni receptor. */
    public static final String BYTES_MENSAJES = "bytes_mensajes";
    public static final String MS_ENUMERACION = "ms_enumeracion";
    /** Parte de {@code ms_busqueda} hasta tener una primera solución, sumada en todas las formaciones. */
    public static final String MS_PRIMERA_SOLUCION = "ms_primera_solucion";
    public static final String MS_BUSQUEDA = "ms_busqueda";
    /** Bytes que reserva la búsqueda que más memoria necesita. No se suman, porque cada una libera los suyos. */
    public static final String BYTES_BUSQUEDA_MAXIMO = "bytes_busqueda_maximo";

    public static final String RONDAS = "rondas";
    /** Rondas de óptimo conocido y mayor que 0: solo en ellas está definido el ratio de calidad. */
    public static final String RONDAS_CON_OPTIMO = "rondas_con_optimo";
    /** Rondas cuyo óptimo no se ha podido calcular. */
    public static final String RONDAS_SIN_OPTIMO = "rondas_sin_optimo";
    /** Suma de los ratios entre el valor de las coaliciones formadas y el óptimo, uno por ronda con óptimo. */
    public static final String SUMA_RATIO_OPTIMO = "suma_ratio_optimo";
    /** Rondas con algún foco resuelto: solo en ellas hay un reparto cuya estabilidad se mide. */
    public static final String RONDAS_CON_REPARTO = "rondas_con_reparto";
    public static final String RONDAS_EN_NUCLEO = "rondas_en_nucleo";
    /** Rondas en las que algún reparto del valor obtenido estaría en el núcleo. */
    public static final String RONDAS_CON_NUCLEO_NO_VACIO = "rondas_con_nucleo_no_vacio";
    public static final String UNIDADES_CON_INCENTIVO = "unidades_con_incentivo";
    public static final String INCENTIVO_MAXIMO = "incentivo_maximo";

    /** Repartos en el núcleo del juego interno de su coalición, de los {@code focos_resueltos} que hay. */
    public static final String REPARTOS_EN_NUCLEO_INTERNO = "repartos_en_nucleo_interno";
    /** Suma de los índices de Gini de los repartos sin pagos negativos, uno por foco resuelto. */
    public static final String SUMA_GINI = "suma_gini";
    public static final String REPARTOS_CON_PAGO_NEGATIVO = "repartos_con_pago_negativo";
    /** Suma de los errores de Shapley aproximado, uno por foco resuelto; 0 con los demás criterios. */
    public static final String SUMA_ERROR_SHAPLEY = "suma_error_shapley";

    /** Obligaciones de la organización que seguían sin cumplirse al caducar el foco o averiarse la unidad. */
    public static final String OBLIGACIONES_INCUMPLIDAS = "obligaciones_incumplidas";

    /** Valor de cada métrica, en el orden de las columnas del CSV. */
    private final Map<String, Double> valores = new LinkedHashMap<>();

    public Metricas() {
        for (String metrica : new String[] {
                VALOR_TOTAL, FOCOS_RESUELTOS, FOCOS_CADUCADOS, MENSAJES, BYTES_MENSAJES, MS_ENUMERACION,
                MS_PRIMERA_SOLUCION, MS_BUSQUEDA, BYTES_BUSQUEDA_MAXIMO,
                RONDAS, RONDAS_CON_OPTIMO, RONDAS_SIN_OPTIMO, SUMA_RATIO_OPTIMO,
                RONDAS_CON_REPARTO, RONDAS_EN_NUCLEO, RONDAS_CON_NUCLEO_NO_VACIO, UNIDADES_CON_INCENTIVO,
                INCENTIVO_MAXIMO, REPARTOS_EN_NUCLEO_INTERNO, SUMA_GINI, REPARTOS_CON_PAGO_NEGATIVO, SUMA_ERROR_SHAPLEY,
                OBLIGACIONES_INCUMPLIDAS}) {
            valores.put(metrica, 0.0);
        }
    }

    /**
     * Acumula un evento:
     * <ul>
     *   <li>{@code mensaje(Bytes)}: un agente envía a otro un mensaje cuyo contenido ocupa {@code Bytes}.</li>
     *   <li>{@code computo(Enumeracion, PrimeraSolucion, Busqueda, Bytes)}: cómputo de una formación de
     *       coaliciones. Son los milisegundos de la enumeración de coaliciones minimales, común a todas las
     *       estrategias; los de la búsqueda propia de cada una, hasta la primera solución y en total, y los
     *       bytes que reserva la búsqueda.</li>
     *   <li>{@code foco_cerrado(Estado, W)}: un foco de valor w_t termina {@code resuelto} o
     *       {@code caducado}. Solo los resueltos aportan su valor.</li>
     *   <li>{@code estabilidad(EnNucleo, ExisteEstable, Unidades, Incentivo)}: comprobación del núcleo de
     *       una ronda con reparto, como la devuelve {@link CalculadoraShapley}.</li>
     *   <li>{@code estabilidad_interna(EnNucleo)}: si el reparto de un foco está en el núcleo del juego
     *       interno de su coalición.</li>
     *   <li>{@code gini(G)}: índice de Gini del reparto de un foco sin pagos negativos.</li>
     *   <li>{@code pago_negativo}: el reparto de un foco tiene algún pago negativo, así que no tiene Gini.</li>
     *   <li>{@code error_shapley(E)}: error del reparto aproximado de un foco frente al exacto.</li>
     *   <li>{@code obligacion_incumplida}: caduca un foco, o se avería un miembro de su coalición, sin que ese
     *       miembro haya cumplido el objetivo que tenía en curso.</li>
     *   <li>{@code optimo_ronda(Valor, Optimo)}: valor de los focos asignados en una ronda, se resuelvan después o
     *       no, y el mayor que se podía asignar. Si el óptimo es 0 no había nada que elegir y no cuenta.</li>
     *   <li>{@code optimo_no_calculado}: el óptimo de una ronda exige demasiado cómputo.</li>
     *   <li>{@code ronda_cerrada}: termina una ronda, con o sin reparto.</li>
     * </ul>
     *
     * @throws IllegalArgumentException si el evento no es ninguno de los anteriores
     */
    public void registrar(Literal evento) {
        switch (evento.getFunctor() + "/" + evento.getArity()) {
            case "mensaje/1" -> {
                double bytes = numero(evento, 0);
                sumar(MENSAJES, 1);
                sumar(BYTES_MENSAJES, bytes);
            }
            case "computo/4" -> {
                double enumeracion = numero(evento, 0);
                double primeraSolucion = numero(evento, 1);
                double busqueda = numero(evento, 2);
                double bytes = numero(evento, 3);
                sumar(MS_ENUMERACION, enumeracion);
                sumar(MS_PRIMERA_SOLUCION, primeraSolucion);
                sumar(MS_BUSQUEDA, busqueda);
                valores.merge(BYTES_BUSQUEDA_MAXIMO, bytes, Double::max);
            }
            case "foco_cerrado/2" -> {
                double w = numero(evento, 1);
                switch (evento.getTerm(0).toString()) {
                    case "resuelto" -> {
                        sumar(FOCOS_RESUELTOS, 1);
                        sumar(VALOR_TOTAL, w);
                    }
                    case "caducado" -> sumar(FOCOS_CADUCADOS, 1);
                    default -> throw new IllegalArgumentException("estado no final: " + evento);
                }
            }
            case "estabilidad/4" -> {
                boolean enNucleo = booleano(evento, 0);
                boolean existeEstable = booleano(evento, 1);
                double unidades = numero(evento, 2);
                double incentivo = numero(evento, 3);
                sumar(RONDAS_CON_REPARTO, 1);
                sumar(RONDAS_EN_NUCLEO, enNucleo ? 1 : 0);
                sumar(RONDAS_CON_NUCLEO_NO_VACIO, existeEstable ? 1 : 0);
                sumar(UNIDADES_CON_INCENTIVO, unidades);
                valores.merge(INCENTIVO_MAXIMO, incentivo, Double::max);
            }
            case "estabilidad_interna/1" -> sumar(REPARTOS_EN_NUCLEO_INTERNO, booleano(evento, 0) ? 1 : 0);
            case "gini/1" -> sumar(SUMA_GINI, numero(evento, 0));
            case "pago_negativo/0" -> sumar(REPARTOS_CON_PAGO_NEGATIVO, 1);
            case "error_shapley/1" -> sumar(SUMA_ERROR_SHAPLEY, numero(evento, 0));
            case "obligacion_incumplida/0" -> sumar(OBLIGACIONES_INCUMPLIDAS, 1);
            case "optimo_ronda/2" -> {
                double valor = numero(evento, 0);
                double optimo = numero(evento, 1);
                if (valor < 0 || valor > optimo) {
                    throw new IllegalArgumentException("el valor debe estar entre 0 y el óptimo: " + evento);
                }
                if (optimo > 0) {
                    sumar(RONDAS_CON_OPTIMO, 1);
                    sumar(SUMA_RATIO_OPTIMO, valor / optimo);
                }
            }
            case "optimo_no_calculado/0" -> sumar(RONDAS_SIN_OPTIMO, 1);
            case "ronda_cerrada/0" -> sumar(RONDAS, 1);
            default -> throw new IllegalArgumentException("evento desconocido: " + evento);
        }
    }

    /** Valor actual de cada métrica, en el orden de las columnas del CSV. */
    public Map<String, Double> valores() {
        return Collections.unmodifiableMap(valores);
    }

    /**
     * Escribe en {@code fichero} el CSV de la ejecución: la cabecera y una fila con su configuración
     * seguida de las métricas. Crea el directorio si no existe y sustituye el fichero si ya existía.
     */
    public void exportar(Path fichero, Map<String, ?> configuracion) throws IOException {
        Map<String, Object> fila = new LinkedHashMap<>(configuracion);
        fila.putAll(valores);
        String csv = String.join(",", fila.keySet()) + "\n"
                + fila.values().stream().map(String::valueOf).collect(Collectors.joining(",")) + "\n";
        Path ruta = fichero.toAbsolutePath();
        Files.createDirectories(ruta.getParent());
        Files.writeString(ruta, csv);
    }

    private void sumar(String metrica, double cantidad) {
        valores.merge(metrica, cantidad, Double::sum);
    }

    private static boolean booleano(Literal evento, int i) {
        return switch (evento.getTerm(i).toString()) {
            case "true" -> true;
            case "false" -> false;
            default -> throw new IllegalArgumentException("se esperaba true o false en el argumento " + (i + 1) + ": " + evento);
        };
    }

    private static double numero(Literal evento, int i) {
        try {
            if (evento.getTerm(i) instanceof NumberTerm n) {
                return n.solve();
            }
        } catch (NoValueException e) {
            // Se trata igual que un argumento que no es un número.
        }
        throw new IllegalArgumentException("se esperaba un número en el argumento " + (i + 1) + ": " + evento);
    }
}
