package rescate.modelo;

/** Casilla de la cuadrícula de la zona de catástrofe. */
public record Posicion(int x, int y) {

    /** Distancia de Manhattan d de eq-llegada, en casillas. */
    public int distancia(Posicion otra) {
        return Math.abs(x - otra.x) + Math.abs(y - otra.y);
    }
}
