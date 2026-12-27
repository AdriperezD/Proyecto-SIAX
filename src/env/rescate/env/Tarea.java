package rescate.env;

import java.util.ArrayList;
import java.util.List;

import cartago.Artifact;
import cartago.ArtifactId;
import cartago.LINK;
import cartago.OPERATION;
import cartago.OpFeedbackParam;
import cartago.OperationException;
import jason.asSyntax.Atom;
import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Especialidad;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Posicion;
import rescate.modelo.Unidad;

/**
 * Tarea de atender un foco de emergencia. Publica los datos del foco y su estado, y comprueba la
 * factibilidad F^r(C, t) de la coalición que lo atiende.
 *
 * <p>Las operaciones reciben la coalición como una lista de pares {@code [Unidad, Rol]}, con el
 * rol de la organización ({@code sanitario}, {@code bombero}...). El instante y el estado de
 * las unidades se consultan a {@link ZonaCatastrofe}. Una operación que falla no cambia el estado.
 */
public class Tarea extends Artifact {

    /** Estado del foco. {@code RESUELTO} y {@code CADUCADO} son finales. */
    public enum Estado {
        PENDIENTE, ASIGNADO, RESUELTO, CADUCADO;

        private Atom atomo() {
            return new Atom(name().toLowerCase());
        }
    }

    private Foco foco;
    private ArtifactId zona;
    private Estado estado;
    /** Coalición asignada; solo tiene sentido en estado {@code ASIGNADO}. */
    private Coalicion asignada;

    /** Coalición con los datos de sus unidades en el instante {@code tau}. */
    private record Consulta(Coalicion coalicion, double tau) {}

    /** Publica {@code foco(Id, Req, X, Y, Dl, W)} (eq-foco) y {@code estado(Id, Estado)}. */
    void init(String id, Object[] req, int x, int y, double dl, double w, ArtifactId zona) {
        double[] requisitos = new double[req.length];
        for (int e = 0; e < req.length; e++) {
            requisitos[e] = ((Number) req[e]).doubleValue();
        }
        this.foco = new Foco(id, requisitos, new Posicion(x, y), dl, w);
        this.zona = zona;
        this.estado = Estado.PENDIENTE;
        defineObsProperty("foco", new Atom(id), foco.req(), x, y, dl, w);
        defineObsProperty("estado", new Atom(id), estado.atomo());
    }

    /**
     * Reserva el foco para una coalición, de modo que ninguna otra lo atienda (eq-asignacion). Falla si
     * el foco no está pendiente o si su plazo ha vencido.
     */
    @OPERATION
    void asignar(Object[] coalicion) throws OperationException {
        // La consulta a la zona libera el artefacto: el estado se comprueba después para que la
        // comprobación y el cambio sean atómicos.
        Consulta c = consultar(coalicion);
        exigir(Estado.PENDIENTE);
        if (foco.dl() <= c.tau()) {
            failed("el plazo del foco " + foco.id() + " ha vencido");
        }
        asignada = c.coalicion();
        cambiarEstado(Estado.ASIGNADO);
        execLinkedOp(zona, "publicarCoalicion", foco.id(), asignada);
    }

    /**
     * Atiende el foco con la coalición indicada, que en la ejecución es siempre la asignada completa: si se
     * avería un miembro, se disuelve antes. Actualiza el estado según {@link #trasAtender}. Falla si el foco
     * no está asignado, si algún miembro no figura con ese rol en la coalición asignada o si alguno no ha
     * llegado todavía a la casilla del foco.
     */
    @OPERATION
    void atender(Object[] coalicion) throws OperationException {
        Consulta c = consultar(coalicion);
        exigir(Estado.ASIGNADO);
        for (AgenteConRol m : c.coalicion().miembros()) {
            if (!estaAsignado(m)) {
                failed(m.unidad().id() + " no está asignada al foco " + foco.id() + " como " + m.rol().rol());
            }
            if (!m.unidad().pos().equals(foco.loc())) {
                failed(m.unidad().id() + " no ha llegado al foco " + foco.id());
            }
        }
        cambiarEstado(trasAtender(c.coalicion(), foco, c.tau()));
    }

    /**
     * Estado del foco tras atenderlo en {@code tau}: resuelto si la coalición es factible; si no lo es,
     * pendiente mientras quede plazo (dl_t > tau) y caducado en otro caso.
     */
    public static Estado trasAtender(Coalicion c, Foco t, double tau) {
        if (Factibilidad.esFactible(c, t, tau)) {
            return Estado.RESUELTO;
        }
        return t.dl() > tau ? Estado.PENDIENTE : Estado.CADUCADO;
    }

    /**
     * Cierra el foco si su plazo ha vencido en {@code tau}. La invoca la zona al avanzar el tiempo, así
     * que no tiene efecto si queda plazo o si el foco ya está cerrado.
     */
    @LINK
    void caducar(double tau) throws OperationException {
        if (debeCaducar(estado, foco, tau)) {
            cambiarEstado(Estado.CADUCADO);
        }
    }

    /**
     * Devuelve a pendiente el foco asignado, porque se ha averiado alguna unidad de su coalición. La invoca la
     * zona; no tiene efecto si el foco no está asignado.
     */
    @LINK
    void anularAsignacion() throws OperationException {
        if (estado == Estado.ASIGNADO) {
            cambiarEstado(Estado.PENDIENTE);
        }
    }

    /** Indica si el foco sigue pendiente en {@code tau} con plazo por delante, es decir, si está en T^r. */
    @LINK
    void consultarPendiente(double tau, OpFeedbackParam<Boolean> pendiente) {
        pendiente.set(estado == Estado.PENDIENTE && foco.dl() > tau);
    }

    /**
     * Indica si un foco abierto caduca en {@code tau}. En tau = dl_t todavía no, porque llegar justo en
     * el plazo es válido (eq-llegada).
     */
    public static boolean debeCaducar(Estado estado, Foco t, double tau) {
        return (estado == Estado.PENDIENTE || estado == Estado.ASIGNADO) && tau > t.dl();
    }

    /**
     * Publica el nuevo estado y avisa a la zona si el foco ya no está activo, porque el estado es final, o si
     * vuelve a estar pendiente.
     */
    private void cambiarEstado(Estado nuevo) throws OperationException {
        boolean libera = estado == Estado.ASIGNADO;
        estado = nuevo;
        updateObsProperty("estado", new Atom(foco.id()), nuevo.atomo());
        if (nuevo == Estado.RESUELTO || nuevo == Estado.CADUCADO) {
            execLinkedOp(zona, "cerrarFoco", foco.id(), libera);
        } else if (nuevo == Estado.PENDIENTE) {
            execLinkedOp(zona, "liberarCoalicion", foco.id());
        }
    }

    private void exigir(Estado requerido) {
        if (estado != requerido) {
            failed("el foco " + foco.id() + " está " + estado.atomo() + ", no " + requerido.atomo());
        }
    }

    private boolean estaAsignado(AgenteConRol m) {
        for (AgenteConRol a : asignada.miembros()) {
            if (a.unidad().id().equals(m.unidad().id()) && a.rol() == m.rol()) {
                return true;
            }
        }
        return false;
    }

    /** Construye la coalición con el estado actual de sus unidades, o hace fallar la operación. */
    private Consulta consultar(Object[] pares) {
        try {
            List<String> ids = new ArrayList<>();
            List<Especialidad> roles = new ArrayList<>();
            for (Object miembro : pares) {
                if (!(miembro instanceof Object[] par && par.length == 2)) {
                    throw new IllegalArgumentException("se esperaba un par [Unidad, Rol]");
                }
                ids.add(par[0].toString());
                roles.add(Especialidad.deRol(par[1].toString()));
            }
            OpFeedbackParam<Double> tau = new OpFeedbackParam<>();
            OpFeedbackParam<List<Unidad>> unidades = new OpFeedbackParam<>();
            execLinkedOp(zona, "consultarUnidades", ids, tau, unidades);
            List<AgenteConRol> miembros = new ArrayList<>();
            for (int i = 0; i < roles.size(); i++) {
                miembros.add(new AgenteConRol(unidades.get().get(i), roles.get(i)));
            }
            return new Consulta(new Coalicion(miembros), tau.get());
        } catch (IllegalArgumentException | OperationException e) {
            failed("coalición no válida para el foco " + foco.id() + ": " + e.getMessage());
            throw new AssertionError("failed siempre lanza una excepción", e);
        }
    }
}
