package rescate.env;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import java.util.stream.Stream;

import jason.NoValueException;
import jason.asSyntax.ListTerm;
import jason.asSyntax.Literal;
import jason.asSyntax.NumberTerm;
import jason.asSyntax.Term;

/**
 * Sucesos de una ejecución agrupados por instante, para repetirla en una página HTML junto a otras ejecuciones. El tiempo de la simulación avanza
 * de uno en uno desde 0, así que la posición de cada grupo en la lista es su instante.
 */
public final class Repeticion {

    /** Plantilla de la página y texto de ella que se sustituye por los datos, con una línea por ejecución. */
    private static final String PLANTILLA = "repeticion.html";
    private static final String HUECO = "/*DATOS*/";
    /** Comienzo de los datos de una ejecución, por el que se reconocen sus líneas en una página ya escrita. */
    private static final String COMIENZO = "{\"configuracion\":";

    /** Avance de la grabación: qué se ha anotado ya. */
    public enum Fase {
        /** Falta alguna unidad inicial. */
        PREPARADA,
        /** Están todas las unidades. */
        OBSERVANDO,
        /** Se han cerrado todos los focos, así que la repetición no admite más sucesos. */
        CERRADA,
        /** Están también los datos de todos los focos. */
        COMPLETA
    }

    /** Lo que ocurre en un instante y la posición de cada unidad en él. */
    private record Instante(Map<String, List<Object>> posiciones, List<Map<String, Object>> sucesos) {
        Instante() {
            this(new LinkedHashMap<>(), new ArrayList<>());
        }
    }

    private final Map<String, ?> configuracion;
    private final int numeroUnidades;
    private final int numeroFocos;
    private List<Object> dimensiones;
    private final Map<String, Object> unidades = new LinkedHashMap<>();
    private final Map<String, Object> focos = new LinkedHashMap<>();
    private final List<Instante> instantes = new ArrayList<>(List.of(new Instante()));
    /** Lo que publica la zona mientras avanza el tiempo, que corresponde al instante que publica después. */
    private Instante siguiente = new Instante();
    private int cierres;

    public Repeticion(Map<String, ?> configuracion, int numeroUnidades, int numeroFocos) {
        this.configuracion = configuracion;
        this.numeroUnidades = numeroUnidades;
        this.numeroFocos = numeroFocos;
    }

    public Fase fase() {
        if (cierres == numeroFocos) {
            return focos.size() == numeroFocos ? Fase.COMPLETA : Fase.CERRADA;
        }
        return unidades.size() == numeroUnidades ? Fase.OBSERVANDO : Fase.PREPARADA;
    }

    /**
     * Anota un suceso, que es una propiedad observable de {@link ZonaCatastrofe} con sus mismos argumentos, en el orden
     * en que esta los publica:
     * <ul>
     *   <li>{@code dimensiones} y la primera {@code unidad} de cada id describen la situación inicial.</li>
     *   <li>{@code foco_activo}, {@code ronda}, {@code coalicion_asignada} y {@code cierre} ocurren en el instante
     *       actual, el último anotado.</li>
     *   <li>Las demás {@code unidad}, {@code averiada} y {@code coalicion_fallida} ocurren al avanzar el tiempo: son
     *       del {@code instante} que se anota a continuación.</li>
     * </ul>
     * Después del último cierre solo tiene efecto {@code foco(Id, Req, X, Y, Dl, W, Estado)}, los datos de un foco y su
     * estado final.
     *
     * @throws IllegalArgumentException si el suceso no es ninguno de los anteriores o su instante no es el que le toca
     */
    public void anotar(Literal suceso) {
        String tipo = suceso.getFunctor() + "/" + suceso.getArity();
        if (tipo.equals("foco/7")) {
            anotarFoco(suceso);
            return;
        }
        if (cierres == numeroFocos) {
            return;
        }
        Instante actual = instantes.get(instantes.size() - 1);
        switch (tipo) {
            case "dimensiones/2" -> dimensiones = List.of(valor(suceso, 0), valor(suceso, 1));
            case "unidad/5" -> {
                String id = suceso.getTerm(0).toString();
                boolean inicial = !unidades.containsKey(id);
                if (inicial) {
                    unidades.put(id, Map.of("cap", valor(suceso, 1), "vel", valor(suceso, 4)));
                }
                (inicial ? actual : siguiente).posiciones().put(id, List.of(valor(suceso, 2), valor(suceso, 3)));
            }
            case "instante/1" -> {
                exigirInstante(suceso, 0, instantes.size());
                // Las unidades que no se han movido siguen donde estaban.
                actual.posiciones().forEach(siguiente.posiciones()::putIfAbsent);
                instantes.add(siguiente);
                siguiente = new Instante();
            }
            case "foco_activo/1" -> actual.sucesos().add(Map.of("tipo", "aparece", "foco", valor(suceso, 0)));
            case "ronda/2" -> {
                exigirInstante(suceso, 1, instantes.size() - 1);
                actual.sucesos().add(Map.of("tipo", "ronda", "ronda", valor(suceso, 0)));
            }
            case "coalicion_asignada/3" -> actual.sucesos().add(
                    Map.of("tipo", "coalicion", "foco", valor(suceso, 1), "miembros", valor(suceso, 2)));
            case "averiada/1" -> siguiente.sucesos().add(Map.of("tipo", "averia", "unidad", valor(suceso, 0)));
            case "coalicion_fallida/3" ->
                siguiente.sucesos().add(Map.of("tipo", "disolucion", "foco", valor(suceso, 1)));
            case "cierre/2" -> {
                exigirInstante(suceso, 1, instantes.size() - 1);
                actual.sucesos().add(Map.of("tipo", "cierre", "foco", valor(suceso, 0)));
                cierres++;
            }
            default -> throw new IllegalArgumentException("suceso desconocido");
        }
    }

    private void anotarFoco(Literal foco) {
        String estado = foco.getTerm(6).toString();
        if (!estado.equals("resuelto") && !estado.equals("caducado")) {
            throw new IllegalArgumentException("estado no final: " + estado);
        }
        focos.put(foco.getTerm(0).toString(), Map.of("req", valor(foco, 1), "x", valor(foco, 2), "y", valor(foco, 3),
                "plazo", valor(foco, 4), "valor", valor(foco, 5), "estado", estado));
    }

    /** Comprueba que los sucesos llegan en orden: el argumento {@code i} tiene que ser el instante {@code esperado}. */
    private static void exigirInstante(Literal suceso, int i, int esperado) {
        if (!(valor(suceso, i) instanceof Double tau && tau == esperado)) {
            throw new IllegalArgumentException("se esperaba el instante " + esperado);
        }
    }

    /**
     * Página HTML que reproduce esta ejecución y las que ya contenía {@code anterior}, otra página como esta o un texto
     * vacío. Si ya tenía una con la misma configuración, la sustituye.
     */
    public String html(String anterior) throws IOException {
        if (fase() != Fase.COMPLETA) {
            throw new IllegalStateException("la grabación no está completa: " + fase());
        }
        String misma = COMIENZO + json(configuracion) + ",";
        String ejecuciones = Stream.concat(
                anterior.lines().filter(linea -> linea.startsWith(COMIENZO) && !linea.startsWith(misma)),
                Stream.of(datos() + ",")).sorted().collect(Collectors.joining("\n"));
        try (InputStream plantilla = Repeticion.class.getResourceAsStream(PLANTILLA)) {
            if (plantilla == null) {
                throw new IOException("falta la plantilla " + PLANTILLA);
            }
            return new String(plantilla.readAllBytes(), StandardCharsets.UTF_8).replace(HUECO, ejecuciones);
        }
    }

    /** Datos de la repetición en JSON. */
    String datos() {
        Map<String, Object> datos = new LinkedHashMap<>();
        datos.put("configuracion", configuracion);
        datos.put("dimensiones", dimensiones);
        datos.put("unidades", unidades);
        datos.put("focos", focos);
        datos.put("instantes", instantes.stream()
                .map(i -> Map.of("posiciones", i.posiciones(), "sucesos", i.sucesos())).toList());
        return json(datos);
    }

    /** Argumento {@code i} de un suceso como número, texto o lista. */
    private static Object valor(Literal suceso, int i) {
        return valor(suceso.getTerm(i));
    }

    private static Object valor(Term termino) {
        if (termino instanceof ListTerm lista) {
            return lista.stream().map(Repeticion::valor).toList();
        }
        if (termino instanceof NumberTerm numero) {
            try {
                return numero.solve();
            } catch (NoValueException e) {
                throw new IllegalArgumentException("número no válido: " + termino, e);
            }
        }
        return termino.toString();
    }

    /** Los textos son ids, roles y opciones de la configuración, sin caracteres que haya que escapar. */
    private static String json(Object valor) {
        if (valor instanceof Map<?, ?> mapa) {
            return mapa.entrySet().stream().map(e -> json(e.getKey()) + ":" + json(e.getValue()))
                    .collect(Collectors.joining(",", "{", "}"));
        }
        if (valor instanceof List<?> lista) {
            return lista.stream().map(Repeticion::json).collect(Collectors.joining(",", "[", "]"));
        }
        return valor instanceof Number ? valor.toString() : "\"" + valor + "\"";
    }
}
