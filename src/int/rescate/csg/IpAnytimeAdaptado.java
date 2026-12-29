package rescate.csg;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.PriorityQueue;
import java.util.TreeMap;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * IP <em>anytime</em> adaptado a valores v(C, t), con la idea de Präntare y Heintz (2020): un subespacio no solo fija
 * los tamaños de las coaliciones, sino también qué foco atiende la de cada tamaño. Así la cota de cada subespacio suma
 * el máximo de cada foco con su tamaño, más ajustada que la de {@link IpAnytime}. Explora los subespacios de mayor a
 * menor cota, hasta que ninguno puede mejorar la mejor solución. Es óptimo en la ronda. No usa ninguna tabla con todos
 * los conjuntos de unidades, sino solo las coaliciones minimales.
 */
public final class IpAnytimeAdaptado implements EstrategiaCSG {

    /** Diferencia por debajo de la cual dos valores son iguales salvo por el redondeo. */
    private static final double TOLERANCIA = 1e-9;

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        return formar(minimales, (valor, cota) -> { });
    }

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales, Progreso progreso) {
        return new Busqueda(new Ronda(minimales), Ronda.sinDesempate(progreso)).resolver();
    }

    /** Opciones de un foco con coaliciones del mismo tamaño y el mayor de sus valores. Sin opciones, no se atiende. */
    private record Grupo(List<Ronda.Opcion> opciones, double maximo) {}

    /**
     * Grupo elegido para cada foco, como posición en su lista, y cota superior del valor. {@code ultimo} es el último
     * foco cuya posición se ha avanzado para llegar a este subespacio.
     */
    private record Subespacio(int[] grupos, int ultimo, double cota) {}

    private static final class Busqueda {
        private final Ronda ronda;
        private final Progreso progreso;
        /** Grupos de cada foco, de mayor a menor máximo. El último es el de no atenderlo. */
        private final List<List<Grupo>> grupos = new ArrayList<>();
        private final Ronda.Opcion[] parcial;
        private Ronda.Opcion[] mejor;
        private double mejorValor;

        Busqueda(Ronda ronda, Progreso progreso) {
            this.ronda = ronda;
            this.progreso = progreso;
            parcial = new Ronda.Opcion[ronda.focos.size()];
            mejor = parcial.clone();
            for (List<Ronda.Opcion> opciones : ronda.opciones) {
                Map<Integer, List<Ronda.Opcion>> porTamano = new TreeMap<>();
                for (Ronda.Opcion o : opciones) {
                    porTamano.computeIfAbsent(Long.bitCount(o.unidades()), s -> new ArrayList<>()).add(o);
                }
                List<Grupo> deFoco = new ArrayList<>();
                for (List<Ronda.Opcion> delTamano : porTamano.values()) {
                    // De mayor a menor valor: en cuanto una no puede mejorar, tampoco las siguientes.
                    delTamano.sort(Comparator.comparingDouble(Ronda.Opcion::valor).reversed());
                    deFoco.add(new Grupo(delTamano, delTamano.get(0).valor()));
                }
                deFoco.add(new Grupo(List.of(), 0));
                deFoco.sort(Comparator.comparingDouble(Grupo::maximo).reversed());
                grupos.add(deFoco);
            }
        }

        Map<Foco, Coalicion> resolver() {
            double cota = 0;
            for (List<Grupo> deFoco : grupos) {
                cota += deFoco.get(0).maximo();
            }
            atenderUnSoloFoco(cota);
            // Los subespacios se generan según hacen falta, porque su número crece exponencialmente con los focos.
            PriorityQueue<Subespacio> pendientes =
                    new PriorityQueue<>(Comparator.comparingDouble(Subespacio::cota).reversed());
            pendientes.add(new Subespacio(new int[parcial.length], 0, cota));
            while (!pendientes.isEmpty() && puedeMejorar(pendientes.peek().cota())) {
                Subespacio s = pendientes.poll();
                explorar(s, 0, 0, 0, s.cota());
                // Avanzar solo desde el último foco genera cada subespacio una vez, siempre después de otro de cota
                // mayor o igual.
                for (int k = s.ultimo(); k < parcial.length; k++) {
                    int siguiente = s.grupos()[k] + 1;
                    if (siguiente < grupos.get(k).size()) {
                        int[] g = s.grupos().clone();
                        g[k] = siguiente;
                        pendientes.add(new Subespacio(g, k, s.cota() - grupos.get(k).get(siguiente - 1).maximo()
                                + grupos.get(k).get(siguiente).maximo()));
                    }
                }
            }
            return ronda.asignacion(mejor);
        }

        /** Primeras soluciones, inmediatas: la mejor coalición de un solo foco. */
        private void atenderUnSoloFoco(double cota) {
            for (int k = 0; k < parcial.length; k++) {
                Grupo g = grupos.get(k).get(0);
                if (puedeMejorar(g.maximo())) {
                    parcial[k] = g.opciones().get(0);
                    guardar(g.maximo(), cota);
                    parcial[k] = null;
                }
            }
        }

        /**
         * Ramificación y poda: prueba las opciones del foco k y los siguientes con las unidades que no están
         * {@code ocupadas}. {@code valor} es el de las ya elegidas y {@code cotaRama}, lo máximo que se puede alcanzar.
         */
        private void explorar(Subespacio s, int k, long ocupadas, double valor, double cotaRama) {
            if (k == parcial.length) {
                if (puedeMejorar(valor)) {
                    guardar(valor, s.cota());
                }
                return;
            }
            Grupo g = grupos.get(k).get(s.grupos()[k]);
            if (g.opciones().isEmpty()) {
                explorar(s, k + 1, ocupadas, valor, cotaRama);
                return;
            }
            // Con índices, porque un iterador por llamada reservaría memoria en cada paso y falsearía la medida.
            for (int i = 0; i < g.opciones().size(); i++) {
                Ronda.Opcion o = g.opciones().get(i);
                double cotaConO = cotaRama - g.maximo() + o.valor();
                if (!puedeMejorar(cotaConO)) {
                    break;
                }
                if ((o.unidades() & ocupadas) == 0) {
                    parcial[k] = o;
                    explorar(s, k + 1, ocupadas | o.unidades(), valor + o.valor(), cotaConO);
                    parcial[k] = null;
                }
            }
        }

        private boolean puedeMejorar(double cota) {
            return cota > mejorValor + TOLERANCIA;
        }

        private void guardar(double valor, double cota) {
            mejorValor = valor;
            mejor = parcial.clone();
            progreso.mejora(valor, cota);
        }
    }
}
