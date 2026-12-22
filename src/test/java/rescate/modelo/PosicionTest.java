package rescate.modelo;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class PosicionTest {

    private static final Posicion ORIGEN = new Posicion(5, 5);
    private static final Posicion DESTINO = new Posicion(3, 8);

    @Test
    void avanzaPrimeroEnHorizontalYDespuesEnVertical() {
        assertEquals(ORIGEN, ORIGEN.avanzar(DESTINO, 0));
        assertEquals(new Posicion(4, 5), ORIGEN.avanzar(DESTINO, 1));
        assertEquals(new Posicion(3, 6), ORIGEN.avanzar(DESTINO, 3));
    }

    @Test
    void llegaTrasRecorrerLaDistanciaYNoSePasa() {
        assertEquals(DESTINO, ORIGEN.avanzar(DESTINO, ORIGEN.distancia(DESTINO)));
        assertEquals(DESTINO, ORIGEN.avanzar(DESTINO, 100));
    }
}
