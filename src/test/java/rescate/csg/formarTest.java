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
        assertEquals(m.nanos(), m.nanosPrimera(), "sin aviso, la primera solución es la final");
    }

    @Test
    void laPrimeraSolucionSeMideHastaElAviso() {
        formar.Medicion<Integer> m = formar.medir(primeraSolucion -> {
            esperar(5);
            primeraSolucion.run();
            esperar(50);
            return 1;
        });
        assertTrue(m.nanosPrimera() >= 5e6, "ns: " + m.nanosPrimera());
        assertTrue(m.nanos() - m.nanosPrimera() >= 50e6, "ns: " + m.nanos() + " y " + m.nanosPrimera());
    }

    @Test
    void laMemoriaCuentaLoQueReservaCadaEjecucion() {
        formar.Medicion<byte[]> m = formar.medir(() -> new byte[1_000_000]);
        assertTrue(m.bytes() >= 1e6 && m.bytes() < 1.1e6, "bytes: " + m.bytes());
    }
}
