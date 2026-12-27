package rescate.csg;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.concurrent.atomic.AtomicInteger;

import org.junit.jupiter.api.Test;

class formarTest {

    private static void esperar(long ms) {
        try {
            Thread.sleep(ms);
        } catch (InterruptedException e) {
            throw new IllegalStateException(e);
        }
    }

    @Test
    void laMedicionDescartaLasPrimerasEjecuciones() {
        AtomicInteger ejecuciones = new AtomicInteger();
        formar.Medicion<String> m = formar.medir(() -> {
            // Solo la primera es lenta, como antes de que Java compile el código.
            esperar(ejecuciones.incrementAndGet() == 1 ? 150 : 1);
            return "resultado";
        });
        assertEquals("resultado", m.resultado());
        assertTrue(ejecuciones.get() > 2, "ejecuciones: " + ejecuciones);
        assertTrue(m.nanos() < 30e6, "ns: " + m.nanos());
    }

    @Test
    void unCalculoLargoNoSeRepite() {
        AtomicInteger ejecuciones = new AtomicInteger();
        formar.Medicion<Integer> m = formar.medir(() -> {
            esperar(1050);
            return ejecuciones.incrementAndGet();
        });
        assertEquals(1, m.resultado());
        assertTrue(m.nanos() >= 1000e6, "ns: " + m.nanos());
    }
}
