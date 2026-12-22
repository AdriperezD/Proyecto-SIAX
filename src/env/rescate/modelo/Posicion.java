package rescate.modelo;

/** Casilla de la cuadrícula de la zona de catástrofe. */
public record Posicion(int x, int y) {

    /** Distancia de Manhattan d de eq-llegada, en casillas. */
    public int distancia(Posicion otra) {
        return Math.abs(x - otra.x) + Math.abs(y - otra.y);
    }

    /**
     * Casilla en la que está quien ha recorrido {@code casillas} desde esta hacia {@code destino},
     * primero en horizontal y después en vertical, sin pasarse del destino.
     */
    public Posicion avanzar(Posicion destino, int casillas) {
        int enX = Math.min(casillas, Math.abs(destino.x - x));
        int enY = Math.min(casillas - enX, Math.abs(destino.y - y));
        return new Posicion(x + enX * Integer.signum(destino.x - x), y + enY * Integer.signum(destino.y - y));
    }
}
