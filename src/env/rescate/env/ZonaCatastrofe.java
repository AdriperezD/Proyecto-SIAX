package rescate.env;

import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Deque;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.SplittableRandom;

import cartago.Artifact;
import cartago.ArtifactConfig;
import cartago.ArtifactId;
import cartago.LINK;
import cartago.OPERATION;
import cartago.ObsProperty;
import cartago.OpFeedbackParam;
import cartago.OperationException;
import jason.asSyntax.Atom;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

/**
 * Zona de catástrofe: cuadrícula de {@link #LADO} x {@link #LADO} casillas, instante actual de
 * simulación, unidades de rescate y focos, que genera a partir de la semilla de la ejecución.
 *
 * <p>El tiempo es discreto y avanza de uno en uno, cuando todas las unidades han terminado sus acciones
 * en el instante actual. Así el resultado no depende del orden en que se ejecuten los agentes. Como los
 * plazos dl_t son enteros, que una unidad llegue en el primer instante entero posterior a su llegada
 * teórica no cambia si llega en plazo (eq-llegada).
 *
 * <p>Abre una ronda en cada instante en que aparecen focos, según un calendario que solo depende de la
 * semilla, o en que se libera alguna unidad y quedan focos pendientes. Sin ninguna de las dos cosas, un foco
 * que no se pudo atender sigue sin poder atenderse. La ronda se abre cuando todas las unidades han
 * terminado el instante, así que las que se liberan en él también participan, y el tiempo no avanza hasta
 * que vuelven a terminar.
 */
public class ZonaCatastrofe extends Artifact {

    /** Lado de la cuadrícula, en casillas. */
    public static final int LADO = 20;

    /** Velocidades vel_i posibles de una unidad, en casillas por unidad de tiempo de simulación. */
    public static final List<Double> VELOCIDADES = List.of(1.0, 2.0, 3.0);

    /** Rango [mínimo, máximo] de la capacidad en la especialidad principal de cada unidad. */
    public static final int PRINCIPAL_MINIMA = 4;
    public static final int PRINCIPAL_MAXIMA = Unidad.CAPACIDAD_MAXIMA;

    /** Rango [mínimo, máximo] de la capacidad en el resto de especialidades. */
    public static final int SECUNDARIA_MINIMA = 0;
    public static final int SECUNDARIA_MAXIMA = 2;

    /** Rango [mínimo, máximo] del número de especialidades que requiere un foco. */
    public static final int REQUERIDAS_MINIMAS = 2;
    public static final int REQUERIDAS_MAXIMAS = 3;

    /**
     * Rango [mínimo, máximo] del requisito en cada especialidad requerida. Con un máximo mayor, las
     * coaliciones minimales de una ronda de 25 unidades y 30 focos pueden no caber en memoria.
     */
    public static final int REQUISITO_MINIMO = 1;
    public static final int REQUISITO_MAXIMO = 3;

    /**
     * Rango [mínimo, máximo] de la holgura entre la aparición de un foco y su plazo dl_t, antes de multiplicarla por el
     * factor de holgura de la ejecución.
     */
    public static final int HOLGURA_MINIMA = 5;
    public static final int HOLGURA_MAXIMA = 20;

    /** Rango [mínimo, máximo] del valor w_t de un foco. */
    public static final int VALOR_MINIMO = 1;
    public static final int VALOR_MAXIMO = 10;

    /** Rango [mínimo, máximo] del número de focos que aparecen a la vez. */
    public static final int APARICION_MINIMA = 1;
    public static final int APARICION_MAXIMA = 3;

    /**
     * Rango [mínimo, máximo] de los instantes entre dos apariciones. Con estos valores, al aparecer focos
     * suele haber a la vez unidades libres y ocupadas; con huecos mayores suelen estar todas libres.
     */
    public static final int INTERVALO_MINIMO = 1;
    public static final int INTERVALO_MAXIMO = 5;

    /** Aparición de {@code focos} focos nuevos en {@code instante}. */
    public record Aparicion(int instante, int focos) {}

    /**
     * Desplazamiento de una unidad hacia {@code destino}, iniciado en el instante {@code salida}. Si {@code
     * averia} no es 0, la unidad se avería esos instantes después de salir.
     */
    private record Viaje(Posicion origen, Posicion destino, double salida, int averia) {}

    /** Ronda en la que se asignó una coalición e ids de sus unidades. */
    private record Asignacion(int ronda, List<String> unidades) {}

    /** Tareas de los focos activos, por id de foco. */
    private final Map<String, ArtifactId> tareas = new LinkedHashMap<>();
    /** Viajes en curso, por id de unidad. */
    private final Map<String, Viaje> viajes = new HashMap<>();
    /** Número de viajes iniciados, por id de unidad. */
    private final Map<String, Integer> viajesIniciados = new HashMap<>();
    /** Coalición que tiene que atender cada foco asignado, por id de foco. */
    private final Map<String, Asignacion> asignaciones = new HashMap<>();
    /** Unidades que ya han terminado sus acciones en el instante actual. */
    private final Set<String> terminadas = new HashSet<>();
    /** Apariciones de focos que faltan, por orden. */
    private final Deque<Aparicion> calendario = new ArrayDeque<>();
    private int numeroUnidades;
    private int focosGenerados;
    private long semilla;
    private double fallos;
    private double holgura;
    /** Si ya se ha abierto una ronda en el instante actual. */
    private boolean rondaAbierta;
    /** Si alguna unidad se ha liberado desde la última vez que se decidió si abrir una ronda. */
    private boolean unidadesLiberadas;
    private Random azarFocos;

    /**
     * Publica {@code dimensiones(Ancho, Alto)}, {@code instante(Tau)}, {@code ronda(R, Tau)}, con el
     * número de la última ronda y el instante en que se abrió (0 si no hay ninguna), {@code
     * focos_por_aparecer(N)} y, por cada unidad, {@code unidad(Id, Cap, X, Y, Vel)}.
     *
     * @param heterogeneidad {@code especializadas} o {@code polivalentes}
     * @param fallos probabilidad de que una unidad se averíe en cada viaje
     * @param holgura factor por el que se multiplica la holgura de los plazos ({@link #crearFocos})
     */
    void init(int semilla, int numeroUnidades, String heterogeneidad, double fallos, double holgura) {
        this.numeroUnidades = numeroUnidades;
        this.fallos = fallos;
        this.holgura = holgura;
        this.semilla = semilla;
        // Los focos usan su propia secuencia para no depender del número de unidades. Se niega la
        // semilla porque con la misma secuencia focos y unidades estarían correlacionados.
        azarFocos = new Random(~(long) semilla);
        defineObsProperty("dimensiones", LADO, LADO);
        defineObsProperty("instante", 0.0);
        defineObsProperty("ronda", 0, 0.0);
        defineObsProperty("focos_por_aparecer", 0);
        for (Unidad u : crearUnidades(numeroUnidades, semilla, heterogeneidad.equals("especializadas"))) {
            defineObsProperty("unidad", new Atom(u.id()), u.cap(), u.pos().x(), u.pos().y(), u.vel());
        }
    }

    /**
     * Programa la aparición de los {@code n} focos de la simulación ({@link #crearCalendario}). Hay que
     * invocarla una sola vez, antes de que el tiempo empiece a avanzar.
     */
    @OPERATION
    void programarFocos(int n) {
        calendario.addAll(crearCalendario(n, semilla));
        getObsProperty("focos_por_aparecer").updateValue(n);
    }

    /**
     * Genera {@code n} focos nuevos en el instante actual. Por cada uno crea su artefacto {@link Tarea},
     * con el id del foco como nombre, y publica {@code foco_activo(Id)}.
     */
    private void generarFocos(int n) throws OperationException {
        for (Foco f : crearFocos(n, focosGenerados + 1, instante(), holgura, azarFocos)) {
            Object[] req = new Object[Especialidad.K];
            for (Especialidad e : Especialidad.values()) {
                req[e.ordinal()] = f.requisito(e);
            }
            tareas.put(f.id(), makeArtifact(f.id(), Tarea.class.getName(),
                    new ArtifactConfig(f.id(), req, f.loc().x(), f.loc().y(), f.dl(), f.w(), getId())));
            defineObsProperty("foco_activo", new Atom(f.id()));
        }
        focosGenerados += n;
        // Después de los focos: quien vea que no falta ninguno por aparecer ya los conoce todos.
        ObsProperty porAparecer = getObsProperty("focos_por_aparecer");
        porAparecer.updateValue(porAparecer.intValue() - n);
    }

    /**
     * Pone en camino a la unidad {@code id} hacia la casilla (x, y); se mueve al avanzar el tiempo. Puede
     * averiarse por el camino ({@link #sortearAveria}). Falla si ya está averiada.
     */
    @OPERATION
    void moverUnidad(String id, int x, int y) {
        if (x < 0 || x >= LADO || y < 0 || y >= LADO) {
            failed("destino fuera de la cuadrícula: (" + x + ", " + y + ")");
        }
        if (hasObsPropertyByTemplate("averiada", new Atom(id))) {
            failed("la unidad " + id + " está averiada");
        }
        Unidad u = unidad(id);
        Posicion destino = new Posicion(x, y);
        int duracion = (int) Math.ceil(u.pos().distancia(destino) / u.vel());
        int averia = sortearAveria(semilla, id, viajesIniciados.merge(id, 1, Integer::sum), fallos, duracion);
        viajes.put(id, new Viaje(u.pos(), destino, instante(), averia));
    }

    /**
     * Indica que la unidad {@code id} ha terminado sus acciones en el instante actual. Cuando lo han
     * indicado todas, si corresponde abrir una ronda se publica {@code ronda(R, Tau)} y todas tienen que
     * volver a indicarlo. En otro caso el tiempo avanza una unidad: caducan los focos vencidos, se
     * averían las unidades a las que les toca ({@link #averiarUnidades}), se mueven las demás que están en
     * camino y se publica el nuevo {@code instante(Tau)}. Una unidad averiada no se vuelve a mover, pero sigue
     * terminando los instantes.
     */
    @OPERATION
    void avanzarTiempo(String id) throws OperationException {
        unidad(id);
        terminadas.add(id);
        if (terminadas.size() < numeroUnidades) {
            return;
        }
        terminadas.clear();
        if (!rondaAbierta && debeAbrirRonda()) {
            rondaAbierta = true;
            getObsProperty("ronda").updateValues(getObsProperty("ronda").intValue(0) + 1, instante());
            return;
        }
        rondaAbierta = false;
        double tau = instante() + 1;
        // Se recorre una copia porque cada tarea que caduca invoca cerrarFoco.
        for (ArtifactId tarea : List.copyOf(tareas.values())) {
            execLinkedOp(tarea, "caducar", tau);
        }
        averiarUnidades(tau);
        // El movimiento y el instante se publican juntos, sin operaciones enlazadas entre medias.
        for (var i = viajes.entrySet().iterator(); i.hasNext();) {
            var entrada = i.next();
            Viaje v = entrada.getValue();
            Unidad u = unidad(entrada.getKey());
            Posicion pos = v.origen().avanzar(v.destino(), (int) (u.vel() * (tau - v.salida())));
            propiedadUnidad(u.id()).updateValues(new Atom(u.id()), u.cap(), pos.x(), pos.y(), u.vel());
            if (pos.equals(v.destino())) {
                i.remove();
            }
        }
        getObsProperty("instante").updateValue(tau);
    }

    /**
     * Publica {@code averiada(Id)} por cada unidad en camino que se avería antes de {@code tau}, que se queda
     * donde estaba en el instante anterior, y disuelve sus coaliciones.
     */
    private void averiarUnidades(double tau) throws OperationException {
        List<String> averiadas = viajes.entrySet().stream()
                .filter(e -> e.getValue().averia() > 0 && tau - e.getValue().salida() >= e.getValue().averia())
                .map(Map.Entry::getKey).sorted().toList();
        for (String id : averiadas) {
            viajes.remove(id);
            defineObsProperty("averiada", new Atom(id));
        }
        // Se recorre una copia porque cada tarea invoca liberarCoalicion.
        for (var asignacion : List.copyOf(asignaciones.entrySet())) {
            if (!Collections.disjoint(asignacion.getValue().unidades(), averiadas)) {
                execLinkedOp(tareas.get(asignacion.getKey()), "anularAsignacion");
            }
        }
    }

    /** Genera los focos que aparecen en el instante actual e indica si hay que abrir una ronda en él. */
    private boolean debeAbrirRonda() throws OperationException {
        boolean liberadas = unidadesLiberadas;
        unidadesLiberadas = false;
        if (!calendario.isEmpty() && calendario.peek().instante() == instante()) {
            generarFocos(calendario.remove().focos());
            return true;
        }
        return liberadas && hayFocosPendientes();
    }

    private boolean hayFocosPendientes() throws OperationException {
        for (ArtifactId tarea : List.copyOf(tareas.values())) {
            OpFeedbackParam<Boolean> pendiente = new OpFeedbackParam<>();
            execLinkedOp(tarea, "consultarPendiente", instante(), pendiente);
            if (pendiente.get()) {
                return true;
            }
        }
        return false;
    }

    private double instante() {
        return getObsProperty("instante").doubleValue();
    }

    private ObsProperty propiedadUnidad(String id) {
        ObsProperty u = getObsPropertyByTemplate("unidad", new Atom(id), null, null, null, null);
        if (u == null) {
            failed("unidad desconocida: " + id);
        }
        return u;
    }

    /** Estado actual de la unidad {@code id}, o hace fallar la operación si no existe. */
    private Unidad unidad(String id) {
        ObsProperty u = propiedadUnidad(id);
        return new Unidad(id, (int[]) u.getValue(1), new Posicion(u.intValue(2), u.intValue(3)), u.doubleValue(4));
    }

    /**
     * Devuelve a otro artefacto el instante actual y el estado de las unidades {@code ids}, en el mismo
     * orden. Falla si alguna no existe.
     */
    @LINK
    void consultarUnidades(List<String> ids, OpFeedbackParam<Double> tau, OpFeedbackParam<List<Unidad>> unidades) {
        List<Unidad> encontradas = new ArrayList<>(ids.size());
        for (String id : ids) {
            encontradas.add(unidad(id));
        }
        tau.set(instante());
        unidades.set(encontradas);
    }

    /**
     * Publica {@code coalicion_asignada(R, Id, Coalicion)}, con la coalición asignada al foco {@code id} en la
     * última ronda como lista de pares {@code [Unidad, Rol]}. Así todas las unidades saben, sin mensajes,
     * qué focos y unidades quedan libres. La invoca la tarea y se conserva al cerrarse el foco.
     */
    @LINK
    void publicarCoalicion(String id, Coalicion coalicion) {
        Object[] miembros = coalicion.miembros().stream()
                .map(m -> new Object[] {new Atom(m.unidad().id()), new Atom(m.rol().rol())}).toArray();
        int ronda = getObsProperty("ronda").intValue(0);
        asignaciones.put(id, new Asignacion(ronda, coalicion.miembros().stream().map(m -> m.unidad().id()).toList()));
        defineObsProperty("coalicion_asignada", ronda, new Atom(id), miembros);
    }

    /**
     * Publica {@code coalicion_fallida(R, Id, Averiadas)}: la coalición asignada al foco {@code id} en la ronda R
     * no lo ha resuelto y el foco vuelve a estar pendiente. Sus unidades se detienen donde están y quedan
     * libres, salvo las averiadas. La invoca la tarea.
     */
    @LINK
    void liberarCoalicion(String id) {
        unidadesLiberadas = true;
        Asignacion asignacion = asignaciones.remove(id);
        viajes.keySet().removeAll(asignacion.unidades());
        Object[] averiadas = asignacion.unidades().stream().map(Atom::new)
                .filter(u -> hasObsPropertyByTemplate("averiada", u)).toArray();
        defineObsProperty("coalicion_fallida", asignacion.ronda(), new Atom(id), averiadas);
    }

    /**
     * Publica {@code cierre(Id, Tau)}, con el instante en que se ha cerrado el foco (su plazo, si ha caducado), y
     * retira la propiedad {@code foco_activo(Id)}. La invoca la tarea del foco al resolverse o caducar;
     * no lo retira si la zona no lo tiene publicado. {@code libera} indica si tenía una coalición asignada,
     * cuyas unidades quedan libres.
     */
    @LINK
    void cerrarFoco(String id, boolean libera) {
        tareas.remove(id);
        asignaciones.remove(id);
        unidadesLiberadas |= libera;
        // Si caduca es porque el tiempo va a avanzar, así que el instante actual es el último de su plazo.
        defineObsProperty("cierre", new Atom(id), instante());
        if (hasObsPropertyByTemplate("foco_activo", new Atom(id))) {
            removeObsPropertyByTemplate("foco_activo", new Atom(id));
        }
    }

    /**
     * Genera {@code n} unidades (eq-unidad), con ids {@code u1} a {@code un}. Cada una tiene una
     * especialidad principal, elegida al azar, con capacidad en [PRINCIPAL_MINIMA, PRINCIPAL_MAXIMA], y
     * capacidad en [SECUNDARIA_MINIMA, SECUNDARIA_MAXIMA] en el resto. Solo puede desempeñar los
     * roles en los que su capacidad no es 0 (eq-roles); la máscara del rol se aplica después, en {@link
     * rescate.modelo.AgenteConRol} (eq-mascara). Ocupa una casilla aleatoria de la cuadrícula y su
     * velocidad es una de {@link #VELOCIDADES}, elegida al azar. La misma semilla da siempre las mismas
     * unidades. Si son {@code especializadas}, solo cambia que su capacidad en el resto es 0.
     */
    public static List<Unidad> crearUnidades(int n, long semilla, boolean especializadas) {
        if (n < 1) {
            throw new IllegalArgumentException("n debe ser >= 1: " + n);
        }
        Random azar = new Random(semilla);
        List<Unidad> unidades = new ArrayList<>(n);
        for (int i = 1; i <= n; i++) {
            int principal = azar.nextInt(Especialidad.K);
            int[] cap = new int[Especialidad.K];
            for (int e = 0; e < Especialidad.K; e++) {
                cap[e] = e == principal
                        ? azar.nextInt(PRINCIPAL_MINIMA, PRINCIPAL_MAXIMA + 1)
                        : azar.nextInt(SECUNDARIA_MINIMA, SECUNDARIA_MAXIMA + 1);
                if (especializadas && e != principal) {
                    cap[e] = 0;
                }
            }
            Posicion pos = new Posicion(azar.nextInt(LADO), azar.nextInt(LADO));
            double vel = VELOCIDADES.get(azar.nextInt(VELOCIDADES.size()));
            unidades.add(new Unidad("u" + i, cap, pos, vel));
        }
        return unidades;
    }

    /**
     * Reparte {@code n} focos en apariciones ordenadas por instante, la primera en el 0. El número de focos
     * de cada una y el intervalo hasta la siguiente son uniformes en sus rangos, salvo la última, que se
     * queda con los que falten. Solo depende de {@code n} y de la semilla, para que todas las estrategias se
     * enfrenten al mismo escenario.
     */
    public static List<Aparicion> crearCalendario(int n, long semilla) {
        if (n < 1) {
            throw new IllegalArgumentException("n debe ser >= 1: " + n);
        }
        // Otro generador distinto del de unidades y focos, y con la semilla negada para no repetir la
        // secuencia de la estrategia aleatoria.
        SplittableRandom azar = new SplittableRandom(~semilla);
        List<Aparicion> calendario = new ArrayList<>();
        int instante = 0;
        for (int restantes = n; restantes > 0;) {
            int focos = Math.min(restantes, azar.nextInt(APARICION_MINIMA, APARICION_MAXIMA + 1));
            calendario.add(new Aparicion(instante, focos));
            restantes -= focos;
            instante += azar.nextInt(INTERVALO_MINIMO, INTERVALO_MAXIMO + 1);
        }
        return calendario;
    }

    /**
     * Sortea si la unidad {@code id} se avería en su viaje número {@code viaje}, con probabilidad {@code
     * fallos}, y cuándo: devuelve los instantes que pasan desde la salida, uniforme entre 1 y {@code duracion}, o
     * 0 si no se avería. Nunca llega al destino si se avería, y sin desplazamiento no hay avería.
     *
     * <p>Solo depende de sus parámetros, y no del orden en que salen las unidades. Con la misma semilla, el viaje
     * enésimo de una unidad tiene la misma suerte con todas las estrategias, y quien se avería con una
     * probabilidad también lo hace con cualquiera mayor.
     */
    public static int sortearAveria(long semilla, String id, int viaje, double fallos, int duracion) {
        if (duracion == 0) {
            return 0;
        }
        // La semilla se mezcla antes de combinarla con la unidad y el viaje. Sin ello, dos unidades distintas
        // podrían tener la misma suerte en ejecuciones con semillas consecutivas.
        long clave = ((long) id.hashCode() << 32) | viaje;
        SplittableRandom azar = new SplittableRandom(new SplittableRandom(semilla).nextLong() ^ clave);
        return azar.nextDouble() < fallos ? azar.nextInt(1, duracion + 1) : 0;
    }

    /**
     * Genera {@code n} focos (eq-foco) que aparecen en {@code tau}, con ids consecutivos a partir de
     * {@code t<primero>}. Cada uno requiere entre REQUERIDAS_MINIMAS y REQUERIDAS_MAXIMAS especialidades
     * distintas; el requisito de cada una, la ubicación, la holgura del plazo y el valor son enteros
     * uniformes en sus rangos. Después la holgura se multiplica por el factor {@code holgura} y se redondea a un
     * entero de al menos 1: con la misma semilla, cambiar el factor solo cambia los plazos. No se garantiza que exista una coalición factible para cada foco.
     */
    public static List<Foco> crearFocos(int n, int primero, double tau, double holgura, Random azar) {
        if (n < 1) {
            throw new IllegalArgumentException("n debe ser >= 1: " + n);
        }
        List<Foco> focos = new ArrayList<>(n);
        for (int i = 0; i < n; i++) {
            List<Especialidad> especialidades = new ArrayList<>(List.of(Especialidad.values()));
            Collections.shuffle(especialidades, azar);
            double[] req = new double[Especialidad.K];
            int requeridas = azar.nextInt(REQUERIDAS_MINIMAS, REQUERIDAS_MAXIMAS + 1);
            for (Especialidad e : especialidades.subList(0, requeridas)) {
                req[e.ordinal()] = azar.nextInt(REQUISITO_MINIMO, REQUISITO_MAXIMO + 1);
            }
            Posicion loc = new Posicion(azar.nextInt(LADO), azar.nextInt(LADO));
            double dl = tau + Math.max(1, Math.round(holgura * azar.nextInt(HOLGURA_MINIMA, HOLGURA_MAXIMA + 1)));
            double w = azar.nextInt(VALOR_MINIMO, VALOR_MAXIMO + 1);
            focos.add(new Foco("t" + (primero + i), req, loc, dl, w));
        }
        return focos;
    }
}
