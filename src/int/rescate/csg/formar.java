package rescate.csg;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.function.LongFunction;
import java.util.function.Supplier;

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
 * Tiempos)}: forma las coaliciones de una ronda con la estrategia indicada. {@code Semilla} es un entero
 * que solo influye en las estrategias con azar.
 *
 * <p>{@code Unidades} es una lista de {@code unidad(Id, Cap, X, Y, Vel)} y {@code Focos}, de
 * {@code foco(Id, Req, X, Y, Dl, W)}, como los publica el entorno. {@code Asignaciones} se unifica con
 * una lista de {@code asignacion(Foco, [[Unidad, Rol], ...])}. El resultado no depende del orden de las
 * listas de entrada. {@code Tiempos} se unifica con {@code tiempos(Enumeracion, Busqueda)}, los
 * milisegundos dedicados a enumerar las coaliciones minimales, lo que es común a todas las estrategias, y
 * a la búsqueda de la estrategia, medidos como indica {@link #medir}. Falla con un error si la estrategia no
 * está implementada.
 */
public class formar extends DefaultInternalAction {

    /** Crea cada estrategia a partir de la semilla, que las deterministas no usan. */
    private static final Map<String, LongFunction<EstrategiaCSG>> ESTRATEGIAS = Map.of(
            "exhaustiva", semilla -> new Exhaustiva(),
            "voraz", semilla -> new Voraz(),
            "aleatoria", Aleatoria::new);

    /** Cada cálculo se repite durante NANOS_MEDICION para medirlo, con este mínimo y este máximo de veces. */
    private static final long NANOS_MEDICION = 100_000_000;
    private static final int REPETICIONES_MINIMAS = 5;
    private static final int REPETICIONES_MAXIMAS = 1000;
    /** Tiempo a partir del cual no se repite más, aunque no se haya alcanzado el mínimo de repeticiones. */
    private static final long NANOS_MAXIMOS = 1_000_000_000;

    /** Resultado de un cálculo y nanosegundos que tarda. */
    record Medicion<T>(T resultado, double nanos) {}

    /**
     * Mide un cálculo repitiéndolo, sin que cambie su resultado. Las primeras ejecuciones son mucho más lentas,
     * porque Java todavía no ha compilado el código, así que se descarta la primera mitad y se toma la mediana del
     * resto. Un cálculo que supera él solo {@link #NANOS_MAXIMOS} no se repite: el arranque pesa poco en él.
     */
    static <T> Medicion<T> medir(Supplier<T> calculo) {
        List<Long> nanos = new ArrayList<>();
        long inicio = System.nanoTime();
        long transcurrido;
        T resultado;
        do {
            long antes = System.nanoTime();
            resultado = calculo.get();
            nanos.add(System.nanoTime() - antes);
            transcurrido = System.nanoTime() - inicio;
        } while (transcurrido < NANOS_MAXIMOS && (nanos.size() < REPETICIONES_MINIMAS
                || (transcurrido < NANOS_MEDICION && nanos.size() < REPETICIONES_MAXIMAS)));
        List<Long> estables = new ArrayList<>(nanos.subList(nanos.size() / 2, nanos.size()));
        Collections.sort(estables);
        return new Medicion<>(resultado, estables.get(estables.size() / 2));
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
        Medicion<Map<Foco, Coalicion>> busqueda = medir(() -> estrategia.formar(enumeracion.resultado()));

        // Traduce el resultado a términos de Jason y lo unifica con los argumentos de salida, Asignaciones y
        // Tiempos: el valor de retorno solo indica si la acción ha tenido éxito.
        ListTerm asignaciones = new ListTermImpl();
        busqueda.resultado().forEach((f, c) -> asignaciones.add(
                ASSyntax.createStructure("asignacion", ASSyntax.createAtom(f.id()), miembros(c))));
        Structure tiempos = ASSyntax.createStructure("tiempos",
                ASSyntax.createNumber(enumeracion.nanos() / 1e6), ASSyntax.createNumber(busqueda.nanos() / 1e6));
        return un.unifies(args[5], asignaciones) && un.unifies(args[6], tiempos);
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
