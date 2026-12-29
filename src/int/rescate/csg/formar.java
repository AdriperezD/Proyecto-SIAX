package rescate.csg;

import java.lang.management.ManagementFactory;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.function.LongFunction;
import java.util.function.Supplier;

import com.sun.management.ThreadMXBean;

import jason.JasonException;
import jason.NoValueException;
import jason.asSemantics.DefaultInternalAction;
import jason.asSemantics.TransitionSystem;
import jason.asSemantics.Unifier;
import jason.asSyntax.ASSyntax;
import jason.asSyntax.ListTerm;
import jason.asSyntax.ListTermImpl;
import jason.asSyntax.NumberTerm;
import jason.asSyntax.Structure;
import jason.asSyntax.Term;
import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

/**
 * Acción interna {@code rescate.csg.formar(Estrategia, Semilla, Unidades, Focos, Tau, Asignaciones,
 * Computo)}: forma las coaliciones de una ronda con la estrategia indicada. {@code Semilla} es un entero
 * que solo influye en las estrategias con azar.
 *
 * <p>{@code Unidades} es una lista de {@code unidad(Id, Cap, X, Y, Vel)} y {@code Focos}, de
 * {@code foco(Id, Req, X, Y, Dl, W)}, como los publica el entorno. {@code Asignaciones} se unifica con
 * una lista de {@code asignacion(Foco, [[Unidad, Rol], ...])}. El resultado no depende del orden de las
 * listas de entrada. {@code Computo} se unifica con {@code computo(Enumeracion, Perfil, Busqueda, Bytes)}:
 * los milisegundos dedicados a enumerar las coaliciones minimales, lo que es común a todas las estrategias; el perfil
 * <em>anytime</em> de la búsqueda; los milisegundos que tarda la búsqueda en terminar, sin contar la enumeración, y los
 * bytes que reserva. Se miden como indica {@link #medir(Function)}. {@code Perfil} es una lista no vacía de
 * {@code solucion(Ms, Valor, Cota)}, una por cada solución de más valor que la anterior: los milisegundos de búsqueda
 * que tarda en encontrarse, su valor y el máximo que podía tener el óptimo según lo explorado hasta entonces. La
 * última es la solución devuelta, y es la única en las estrategias que no tienen ninguna hasta terminar. Falla con un
 * error si la estrategia no está implementada.
 */
public class formar extends DefaultInternalAction {

    /** Crea cada estrategia a partir de la semilla, que las deterministas no usan. */
    private static final Map<String, LongFunction<EstrategiaCSG>> ESTRATEGIAS = Map.of(
            "exhaustiva", semilla -> new Exhaustiva(),
            "idp", semilla -> new Idp(),
            "ip_anytime", semilla -> new IpAnytime(),
            "idp_foco_a_foco", semilla -> new FocoAFoco((v, cota, progreso) -> Idp.resolver(v)),
            "ip_anytime_foco_a_foco", semilla -> new FocoAFoco(IpAnytime::resolver),
            "idp_adaptado", semilla -> new IdpAdaptado(),
            "ip_anytime_adaptado", semilla -> new IpAnytimeAdaptado(),
            "voraz", semilla -> new Voraz(),
            "aleatoria", Aleatoria::new);

    /** Cada cálculo se repite durante NANOS_MEDICION para medirlo, con este mínimo y este máximo de veces. */
    private static final long NANOS_MEDICION = 100_000_000;
    private static final int REPETICIONES_MINIMAS = 5;
    private static final int REPETICIONES_MAXIMAS = 1000;
    /** Tiempo a partir del cual no se repite más, aunque no se haya alcanzado el mínimo de repeticiones. */
    private static final long NANOS_MAXIMOS = 1_000_000_000;

    /** Cuenta la memoria que reserva cada hilo. */
    private static final ThreadMXBean HILOS = (ThreadMXBean) ManagementFactory.getThreadMXBean();

    /** Solución intermedia de una búsqueda, con los nanosegundos que tarda en encontrarse. */
    record Solucion(double nanos, double valor, double cota) {}

    /** Resultado de un cálculo, sus soluciones intermedias, nanosegundos que tarda en terminar y bytes que reserva. */
    record Medicion<T>(T resultado, List<Solucion> soluciones, double nanos, double bytes) {}

    /**
     * Anota las soluciones de más valor que la anterior de una ejecución. Reutiliza los vectores en las siguientes
     * para no reservar memoria mientras se mide.
     */
    private static final class Anotador implements EstrategiaCSG.Progreso {
        private long[] instantes = new long[16];
        private double[] valores = new double[16];
        private double[] cotas = new double[16];
        private int total;

        @Override
        public void mejora(double valor, double cota) {
            // Una solución del mismo valor solo mejora el desempate.
            if (total > 0 && valor <= valores[total - 1]) {
                return;
            }
            if (total == instantes.length) {
                instantes = Arrays.copyOf(instantes, 2 * total);
                valores = Arrays.copyOf(valores, 2 * total);
                cotas = Arrays.copyOf(cotas, 2 * total);
            }
            instantes[total] = System.nanoTime();
            valores[total] = valor;
            cotas[total] = cota;
            total++;
        }
    }

    /** Mide un cálculo que no tiene ninguna solución hasta que termina. */
    static <T> Medicion<T> medir(Supplier<T> calculo) {
        return medir(progreso -> calculo.get());
    }

    /**
     * Mide un cálculo repitiéndolo, sin que cambien su resultado ni sus soluciones intermedias. Las primeras ejecuciones
     * son mucho más lentas, porque Java todavía no ha compilado el código, así que se descarta la primera mitad y se
     * toma la mediana del resto. Un cálculo que supera él solo {@link #NANOS_MAXIMOS} no se repite: el arranque pesa
     * poco en él.
     *
     * <p>Los bytes son todos los que reserva este hilo, aunque los libere antes de terminar: son una cota superior
     * de la memoria que ocupa a la vez y, a diferencia del uso del montículo, no dependen del recolector de basura ni
     * de los demás agentes. El cálculo no debe repartir su trabajo entre otros hilos, porque no se contarían.
     */
    static <T> Medicion<T> medir(Function<EstrategiaCSG.Progreso, T> calculo) {
        List<Long> nanos = new ArrayList<>();
        List<Long> bytes = new ArrayList<>();
        // Por cada solución intermedia, lo que ha tardado en cada ejecución.
        List<List<Long>> nanosSolucion = new ArrayList<>();
        Anotador anotador = new Anotador();
        long inicio = System.nanoTime();
        long transcurrido;
        T resultado;
        do {
            anotador.total = 0;
            long bytesAntes = HILOS.getCurrentThreadAllocatedBytes();
            long comienzo = System.nanoTime();
            resultado = calculo.apply(anotador);
            nanos.add(System.nanoTime() - comienzo);
            bytes.add(HILOS.getCurrentThreadAllocatedBytes() - bytesAntes);
            for (int i = 0; i < anotador.total; i++) {
                if (i == nanosSolucion.size()) {
                    nanosSolucion.add(new ArrayList<>());
                }
                nanosSolucion.get(i).add(anotador.instantes[i] - comienzo);
            }
            transcurrido = System.nanoTime() - inicio;
        } while (transcurrido < NANOS_MAXIMOS && (nanos.size() < REPETICIONES_MINIMAS
                || (transcurrido < NANOS_MEDICION && nanos.size() < REPETICIONES_MAXIMAS)));
        List<Solucion> soluciones = new ArrayList<>();
        for (int i = 0; i < nanosSolucion.size(); i++) {
            soluciones.add(new Solucion(mediana(nanosSolucion.get(i)), anotador.valores[i], anotador.cotas[i]));
        }
        return new Medicion<>(resultado, soluciones, mediana(nanos), mediana(bytes));
    }

    /** Mediana de la segunda mitad de las medidas. */
    private static long mediana(List<Long> medidas) {
        List<Long> estables = new ArrayList<>(medidas.subList(medidas.size() / 2, medidas.size()));
        Collections.sort(estables);
        return estables.get(estables.size() / 2);
    }

    @Override
    public int getMinArgs() {
        return 7;
    }

    @Override
    public int getMaxArgs() {
        return 7;
    }

    @Override
    public Object execute(TransitionSystem ts, Unifier un, Term[] args) throws Exception {
        checkArguments(args);

        LongFunction<EstrategiaCSG> creador = ESTRATEGIAS.get(args[0].toString());
        if (creador == null) {
            throw new JasonException("estrategia no implementada: " + args[0]);
        }
        EstrategiaCSG estrategia = creador.apply((long) numero(args[1]));

        // Traduce las unidades y los focos de términos de Jason a objetos del modelo en Java.
        List<Unidad> libres = new ArrayList<>();
        for (Term t : (ListTerm) args[2]) {
            Structure u = (Structure) t;
            double[] valores = numeros(u.getTerm(1));
            int[] cap = new int[valores.length];
            for (int e = 0; e < cap.length; e++) {
                cap[e] = (int) valores[e];
            }
            libres.add(new Unidad(u.getTerm(0).toString(), cap, posicion(u), numero(u.getTerm(4))));
        }
        libres.sort(Comparator.comparing(Unidad::id));
        List<Foco> focos = new ArrayList<>();
        for (Term t : (ListTerm) args[3]) {
            Structure f = (Structure) t;
            focos.add(new Foco(f.getTerm(0).toString(), numeros(f.getTerm(1)), posicion(f),
                    numero(f.getTerm(4)), numero(f.getTerm(5))));
        }
        focos.sort(Comparator.comparing(Foco::id));

        // Enumera las coaliciones minimales de cada foco y busca la asignación, midiendo cada fase por separado.
        double tau = numero(args[4]);
        Medicion<Map<Foco, List<Coalicion>>> enumeracion = medir(() -> {
            Map<Foco, List<Coalicion>> minimales = new LinkedHashMap<>();
            for (Foco f : focos) {
                minimales.put(f, Factibilidad.coalicionesMinimales(libres, f, tau));
            }
            return minimales;
        });
        Medicion<Map<Foco, Coalicion>> busqueda = medir(
                progreso -> estrategia.formar(enumeracion.resultado(), progreso));

        // Traduce el resultado a términos de Jason y lo unifica con los argumentos de salida, Asignaciones y
        // Computo: el valor de retorno solo indica si la acción ha tenido éxito.
        ListTerm asignaciones = new ListTermImpl();
        busqueda.resultado().forEach((f, c) -> asignaciones.add(
                ASSyntax.createStructure("asignacion", ASSyntax.createAtom(f.id()), miembros(c))));
        Structure computo = ASSyntax.createStructure("computo",
                ASSyntax.createNumber(enumeracion.nanos() / 1e6), perfil(enumeracion.resultado(), busqueda),
                ASSyntax.createNumber(busqueda.nanos() / 1e6), ASSyntax.createNumber(busqueda.bytes()));
        return un.unifies(args[5], asignaciones) && un.unifies(args[6], computo);
    }

    /** Perfil <em>anytime</em> de la búsqueda, como términos de Jason. */
    private static ListTerm perfil(Map<Foco, List<Coalicion>> minimales, Medicion<Map<Foco, Coalicion>> busqueda) {
        // Ninguna solución puede valer más que todos los focos atendibles juntos.
        double cotaTrivial = minimales.entrySet().stream().filter(e -> !e.getValue().isEmpty())
                .mapToDouble(e -> e.getKey().w()).sum();
        List<Solucion> soluciones = busqueda.soluciones();
        if (soluciones.isEmpty()) {
            double valor = busqueda.resultado().keySet().stream().mapToDouble(Foco::w).sum();
            soluciones = List.of(new Solucion(busqueda.nanos(), valor, cotaTrivial));
        }
        ListTerm perfil = new ListTermImpl();
        for (Solucion s : soluciones) {
            perfil.add(ASSyntax.createStructure("solucion", ASSyntax.createNumber(s.nanos() / 1e6),
                    ASSyntax.createNumber(s.valor()), ASSyntax.createNumber(Math.min(s.cota(), cotaTrivial))));
        }
        return perfil;
    }

    private static ListTerm miembros(Coalicion c) {
        ListTerm miembros = new ListTermImpl();
        for (AgenteConRol m : c.miembros()) {
            miembros.add(ASSyntax.createList(ASSyntax.createAtom(m.unidad().id()), ASSyntax.createAtom(m.rol().rol())));
        }
        return miembros;
    }

    /** Casilla de una unidad o de un foco, que la llevan en los argumentos 2 y 3. */
    private static Posicion posicion(Structure s) throws NoValueException {
        return new Posicion((int) numero(s.getTerm(2)), (int) numero(s.getTerm(3)));
    }

    private static double[] numeros(Term lista) throws NoValueException {
        List<Term> terminos = ((ListTerm) lista).getAsList();
        double[] valores = new double[terminos.size()];
        for (int i = 0; i < valores.length; i++) {
            valores[i] = numero(terminos.get(i));
        }
        return valores;
    }

    private static double numero(Term t) throws NoValueException {
        return ((NumberTerm) t).solve();
    }
}
