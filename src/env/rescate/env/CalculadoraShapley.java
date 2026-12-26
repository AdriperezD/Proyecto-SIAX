package rescate.env;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import cartago.Artifact;
import cartago.OPERATION;
import cartago.OpFeedbackParam;
import jason.asSyntax.Atom;
import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;
import rescate.reparto.CriterioReparto;
import rescate.reparto.Estabilidad;
import rescate.reparto.Igualitario;
import rescate.reparto.Medidas;
import rescate.reparto.Proporcional;
import rescate.reparto.RepartoEstable;
import rescate.reparto.ShapleyAproximado;
import rescate.reparto.ShapleyExacto;

/**
 * Calcula el reparto del valor de los focos resueltos y comprueba su estabilidad. Ambas cosas dependen de
 * lo que cada grupo podría haber conseguido al abrirse la ronda, así que guarda las unidades libres y los
 * focos pendientes de ese instante: después las unidades se desplazan.
 */
public class CalculadoraShapley extends Artifact {

    private static final double TOLERANCIA = 1e-6;

    private long semilla;
    private double tau;
    /** Unidades libres A^r y focos pendientes T^r de la ronda, por id; {@code null} antes de la primera. */
    private Map<String, Unidad> libres;
    private Map<String, Foco> pendientes;

    /** {@code semilla} solo influye en el valor de Shapley aproximado. */
    void init(int semilla) {
        this.semilla = semilla;
    }

    /**
     * Guarda la situación al abrir una ronda en {@code tau} y sustituye la anterior. Cada unidad es una lista
     * {@code [Id, Cap, X, Y, Vel]} y cada foco, {@code [Id, Req, X, Y, Dl, W]}.
     */
    @OPERATION
    void abrirRonda(Object[] unidades, Object[] focos, double tau) {
        Map<String, Unidad> nuevasUnidades = new LinkedHashMap<>();
        for (Object o : unidades) {
            Object[] u = (Object[]) o;
            double[] valores = numeros(u[1]);
            int[] cap = new int[valores.length];
            for (int e = 0; e < cap.length; e++) {
                cap[e] = (int) valores[e];
            }
            Unidad unidad = new Unidad(u[0].toString(), cap, posicion(u), numero(u[4]));
            nuevasUnidades.put(unidad.id(), unidad);
        }
        Map<String, Foco> nuevosFocos = new LinkedHashMap<>();
        for (Object o : focos) {
            Object[] f = (Object[]) o;
            Foco foco = new Foco(f[0].toString(), numeros(f[1]), posicion(f), numero(f[4]), numero(f[5]));
            nuevosFocos.put(foco.id(), foco);
        }
        this.tau = tau;
        libres = nuevasUnidades;
        pendientes = nuevosFocos;
    }

    /**
     * Reparte el valor de un foco resuelto entre su coalición, una lista de pares {@code [Unidad, Rol]}.
     * {@code criterio} es {@code igualitario}, {@code proporcional}, {@code shapley} o
     * {@code shapley_aproximado}, el único que usa las {@code m} permutaciones. {@code pagos} devuelve una
     * lista de pares {@code [Unidad, Pago]}. Falla si el foco o alguna unidad no estaban en la ronda.
     */
    @OPERATION
    void repartir(Object[] coalicion, String foco, String criterio, int m, OpFeedbackParam<Object[]> pagos) {
        exigirRonda();
        try {
            Foco t = buscar(pendientes, foco);
            List<Object> pares = new ArrayList<>();
            criterio(criterio, m).repartir(coalicion(coalicion), t)
                    .forEach((id, x) -> pares.add(new Object[] {new Atom(id), x}));
            pagos.set(pares.toArray());
        } catch (IllegalArgumentException e) {
            failed("no se puede repartir el foco " + foco + ": " + e.getMessage());
        }
    }

    /** Índice de Gini de los pagos de una coalición ({@link Medidas#gini}). Falla si alguno es negativo. */
    @OPERATION
    void calcularGini(Object[] pagos, OpFeedbackParam<Double> gini) {
        try {
            gini.set(Medidas.gini(porUnidad(pagos)));
        } catch (IllegalArgumentException e) {
            failed(e.getMessage());
        }
    }

    /**
     * Error de los pagos de una coalición respecto a su valor de Shapley exacto ({@link
     * Medidas#errorRelativo}). Falla si el foco o alguna unidad no estaban en la ronda.
     */
    @OPERATION
    void calcularErrorShapley(Object[] coalicion, String foco, Object[] pagos, OpFeedbackParam<Double> error) {
        exigirRonda();
        try {
            Foco t = buscar(pendientes, foco);
            Map<String, Double> exacto = criterio("shapley", 0).repartir(coalicion(coalicion), t);
            error.set(Medidas.errorRelativo(porUnidad(pagos), exacto, t.w()));
        } catch (IllegalArgumentException e) {
            failed("no se puede medir el error del foco " + foco + ": " + e.getMessage());
        }
    }

    /**
     * Comprueba si los pagos de todas las coaliciones de la ronda, una lista de pares {@code [Unidad, Pago]},
     * están en el núcleo ({@link Estabilidad}). {@code existeEstable} indica si algún otro reparto del mismo
     * valor lo estaría: si no, ningún criterio puede ser estable con las coaliciones formadas.
     */
    @OPERATION
    void comprobarNucleo(Object[] pagos, OpFeedbackParam<Boolean> enNucleo, OpFeedbackParam<Boolean> existeEstable,
            OpFeedbackParam<Integer> unidadesConIncentivo, OpFeedbackParam<Double> incentivoMaximo) {
        exigirRonda();
        Map<String, Double> porUnidad = porUnidad(pagos);
        double total = porUnidad.values().stream().mapToDouble(Double::doubleValue).sum();
        Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
        for (Foco t : pendientes.values()) {
            minimales.put(t, Factibilidad.coalicionesMinimales(List.copyOf(libres.values()), t, tau));
        }
        Estabilidad e = Estabilidad.comprobar(minimales, porUnidad);
        enNucleo.set(e.enNucleo());
        existeEstable.set(RepartoEstable.minimoPagoTotal(minimales) <= total + TOLERANCIA);
        unidadesConIncentivo.set(e.unidadesConIncentivo());
        incentivoMaximo.set(e.incentivoMaximo());
    }

    /** Coalición a partir de pares {@code [Unidad, Rol]}, con las unidades como estaban al abrirse la ronda. */
    private Coalicion coalicion(Object[] pares) {
        List<AgenteConRol> miembros = new ArrayList<>();
        for (Object o : pares) {
            Object[] par = (Object[]) o;
            miembros.add(new AgenteConRol(buscar(libres, par[0].toString()), Especialidad.deRol(par[1].toString())));
        }
        return new Coalicion(miembros);
    }

    private static Map<String, Double> porUnidad(Object[] pagos) {
        Map<String, Double> porUnidad = new HashMap<>();
        for (Object o : pagos) {
            Object[] par = (Object[]) o;
            porUnidad.put(par[0].toString(), numero(par[1]));
        }
        return porUnidad;
    }

    private CriterioReparto criterio(String nombre, int m) {
        List<Foco> focos = List.copyOf(pendientes.values());
        return switch (nombre) {
            case "igualitario" -> new Igualitario();
            case "proporcional" -> new Proporcional();
            case "shapley" -> new ShapleyExacto(focos, tau);
            case "shapley_aproximado" -> new ShapleyAproximado(focos, tau, m, semilla);
            default -> throw new IllegalArgumentException("criterio desconocido: " + nombre);
        };
    }

    private void exigirRonda() {
        if (libres == null) {
            failed("no se ha abierto ninguna ronda");
        }
    }

    private static <T> T buscar(Map<String, T> elementos, String id) {
        T elemento = elementos.get(id);
        if (elemento == null) {
            throw new IllegalArgumentException(id + " no estaba en la ronda");
        }
        return elemento;
    }

    /** Casilla de una unidad o de un foco, que la llevan en las posiciones 2 y 3. */
    private static Posicion posicion(Object[] datos) {
        return new Posicion((int) numero(datos[2]), (int) numero(datos[3]));
    }

    private static double[] numeros(Object lista) {
        Object[] elementos = (Object[]) lista;
        double[] valores = new double[elementos.length];
        for (int i = 0; i < valores.length; i++) {
            valores[i] = numero(elementos[i]);
        }
        return valores;
    }

    private static double numero(Object o) {
        return ((Number) o).doubleValue();
    }
}
