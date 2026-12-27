package rescate.reparto;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import rescate.modelo.AgenteConRol;
import rescate.modelo.Coalicion;
import rescate.modelo.Factibilidad;
import rescate.modelo.Foco;
import rescate.modelo.Unidad;

/**
 * Juego interno de una coalición, al que se aplica el valor de Shapley: cada subgrupo propio S vale
 * v^r(S) (eq-caracteristica), lo que conseguiría por su cuenta en la ronda, y la coalición completa
 * vale w_t. Los subgrupos se representan con máscaras de bits: el bit i es el miembro i.
 */
final class JuegoInterno {

    /** Foco que puede resolver algún subgrupo: miembros que llegan en plazo y coaliciones minimales. */
    private record Alternativa(double w, int enPlazo, int[] minimales) {
    }

    private final List<String> ids = new ArrayList<>();
    private final double valorTotal;
    private final List<Alternativa> alternativas = new ArrayList<>();

    /** {@code focos} son los focos pendientes T^r de la ronda, abierta en el instante {@code tau}. */
    JuegoInterno(Coalicion c, Foco t, List<Foco> focos, double tau) {
        List<Unidad> unidades = c.miembros().stream().map(AgenteConRol::unidad).toList();
        for (Unidad u : unidades) {
            ids.add(u.id());
        }
        valorTotal = t.w();
        for (Foco f : focos) {
            int[] minimales = Factibilidad.coalicionesMinimales(unidades, f, tau).stream()
                    .mapToInt(this::mascara).toArray();
            if (minimales.length == 0) {
                continue;
            }
            int enPlazo = 0;
            for (int i = 0; i < unidades.size(); i++) {
                if (tau + unidades.get(i).tiempoViaje(f.loc()) <= f.dl()) {
                    enPlazo |= 1 << i;
                }
            }
            alternativas.add(new Alternativa(f.w(), enPlazo, minimales));
        }
    }

    private int mascara(Coalicion c) {
        int mascara = 0;
        for (AgenteConRol m : c.miembros()) {
            mascara |= 1 << ids.indexOf(m.unidad().id());
        }
        return mascara;
    }

    int jugadores() {
        return ids.size();
    }

    /**
     * Valor del subgrupo {@code s}. Puede resolver un foco si contiene una coalición minimal y todos
     * sus miembros llegan en plazo, ya que v^r(S) les da un rol a todos: uno lento lo impide.
     */
    double valor(int s) {
        if (s == (1 << jugadores()) - 1) {
            return valorTotal;
        }
        double mejor = 0;
        for (Alternativa a : alternativas) {
            if (a.w > mejor && (s & ~a.enPlazo) == 0 && contieneAlguna(s, a.minimales)) {
                mejor = a.w;
            }
        }
        return mejor;
    }

    private static boolean contieneAlguna(int s, int[] minimales) {
        for (int m : minimales) {
            if ((m & ~s) == 0) {
                return true;
            }
        }
        return false;
    }

    /**
     * Indica si el reparto está en el núcleo del juego interno: ningún subgrupo propio S vale más que lo que
     * recibe, salvo por {@code tolerancia}. La coalición completa recibe siempre su valor w_t.
     */
    boolean enNucleo(Map<String, Double> pagos, double tolerancia) {
        for (int s = 1; s < (1 << jugadores()) - 1; s++) {
            double recibido = 0;
            for (int i = 0; i < jugadores(); i++) {
                if ((s & (1 << i)) != 0) {
                    recibido += pagos.get(ids.get(i));
                }
            }
            if (valor(s) - recibido > tolerancia) {
                return false;
            }
        }
        return true;
    }

    /** Asocia a cada miembro, por id, el pago de su posición. */
    Map<String, Double> pagos(double[] x) {
        Map<String, Double> pagos = new LinkedHashMap<>();
        for (int i = 0; i < x.length; i++) {
            pagos.put(ids.get(i), x[i]);
        }
        return pagos;
    }
}
