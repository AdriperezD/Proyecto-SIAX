package rescate.csg;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import rescate.modelo.Coalicion;
import rescate.modelo.Foco;

/**
 * IDP, programación dinámica mejorada (Rahwan y Jennings, 2008), aplicada a la ronda completa
 * ({@link JuegoConjunto}). Calcula, de menor a mayor, lo máximo que obtiene cada coalición entera o dividida en dos, y
 * omite las divisiones que no hacen falta para llegar al óptimo. Con n jugadores, entre unidades y focos, su tiempo
 * crece como 3^n y su memoria como 2^n, sea cual sea el valor de las coaliciones, y no tiene ninguna solución hasta
 * terminar.
 */
public final class Idp implements EstrategiaCSG {

    @Override
    public Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales) {
        return JuegoConjunto.formar(new Ronda(minimales), (v, cota, progreso) -> resolver(v), (valor, cota) -> { });
    }

    /** Estructura de coaliciones de valor máximo; {@code v} es como en {@link JuegoConjunto.AlgoritmoCSG}. */
    static List<Integer> resolver(double[] v) {
        // f[c] es lo máximo que se obtiene con c, entera o con las divisiones que no se omiten.
        double[] f = v.clone();
        // Toda parte de c es un número menor que c, así que ya está calculada.
        for (int c = 1; c < f.length; c++) {
            int parte = mejorDivision(f, c);
            if (parte != 0) {
                f[c] = Math.max(v[c], f[parte] + f[c ^ parte]);
            }
        }
        List<Integer> estructura = new ArrayList<>();
        dividir(v, f, f.length - 1, estructura);
        return estructura;
    }

    /**
     * Una de las dos partes de la mejor división de {@code c}, o 0 si no hay ninguna que considerar. Una coalición de s
     * jugadores, salvo la que los contiene a todos, solo se divide si su parte mayor no supera los n - s restantes:
     * a las estructuras que se obtienen con otras divisiones también se llega por este otro camino.
     */
    private static int mejorDivision(double[] f, int c) {
        int n = Integer.bitCount(f.length - 1);
        int s = Integer.bitCount(c);
        int parteMaxima = s == n ? n : n - s;
        if (s < 2 || (s + 1) / 2 > parteMaxima) {
            return 0;
        }
        int mejor = 0;
        double mejorValor = -1;
        // Se fija un jugador en la otra parte para no evaluar cada división dos veces.
        int resto = c & (c - 1);
        for (int parte = resto; parte != 0; parte = (parte - 1) & resto) {
            int tam = Integer.bitCount(parte);
            if (Math.max(tam, s - tam) <= parteMaxima) {
                double valor = f[parte] + f[c ^ parte];
                if (valor > mejorValor) {
                    mejorValor = valor;
                    mejor = parte;
                }
            }
        }
        return mejor;
    }

    /** Recupera la estructura repitiendo las divisiones, en vez de guardarlas en otra tabla. */
    private static void dividir(double[] v, double[] f, int c, List<Integer> estructura) {
        if (f[c] > v[c]) {
            int parte = mejorDivision(f, c);
            dividir(v, f, parte, estructura);
            dividir(v, f, c ^ parte, estructura);
        } else {
            estructura.add(c);
        }
    }
}
