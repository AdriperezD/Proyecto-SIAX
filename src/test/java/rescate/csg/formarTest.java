package rescate.csg;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.List;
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
        assertEquals(List.of(), m.soluciones());
    }

    @Test
    void cadaSolucionSeMideCuandoMejoraElValor() {
        formar.Medicion<Integer> m = formar.medir(progreso -> {
            esperar(5);
            progreso.mejora(3, 9);
            esperar(5);
            progreso.mejora(3, 8);
            progreso.mejora(7, 8);
            esperar(50);
            return 1;
        });
        assertEquals(List.of(3.0, 7.0), m.soluciones().stream().map(formar.Solucion::valor).toList());
        assertEquals(List.of(9.0, 8.0), m.soluciones().stream().map(formar.Solucion::cota).toList());
        double primera = m.soluciones().get(0).nanos();
        double segunda = m.soluciones().get(1).nanos();
        assertTrue(primera >= 5e6 && segunda - primera >= 4e6, "ns: " + m);
        assertTrue(m.nanos() - segunda >= 50e6, "ns: " + m);
    }

    @Test
    void laMemoriaCuentaLoQueReservaCadaEjecucion() {
        formar.Medicion<byte[]> m = formar.medir(() -> new byte[1_000_000]);
        assertTrue(m.bytes() >= 1e6 && m.bytes() < 1.1e6, "bytes: " + m.bytes());
    }
}
