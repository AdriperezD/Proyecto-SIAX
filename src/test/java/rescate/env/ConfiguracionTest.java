package rescate.env;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.util.Properties;

import org.junit.jupiter.api.Test;

class ConfiguracionTest {

    private static Properties propiedades(String... claveValor) {
        Properties p = new Properties();
        for (int i = 0; i < claveValor.length; i += 2) {
            p.setProperty("rescate." + claveValor[i], claveValor[i + 1]);
        }
        return p;
    }

    @Test
    void vorazEsCentralizada() {
        assertEquals("centralizada", Configuracion.leer(propiedades("estrategia", "voraz")).variante());
    }

    @Test
    void contractNetEsDescentralizada() {
        assertEquals("descentralizada", Configuracion.leer(propiedades("estrategia", "contract_net")).variante());
    }

    @Test
    void sinParametrosUsaLosValoresPorDefecto() {
        assertEquals(new Configuracion.Parametros("voraz", "centralizada", "igualitario", 1000, "polivalentes", 1, 8, 3, 0, 1, false),
                Configuracion.leer(propiedades()));
    }

    @Test
    void rechazaEstrategiaDesconocida() {
        assertThrows(IllegalArgumentException.class,
                () -> Configuracion.leer(propiedades("estrategia", "desconocida")));
    }

    @Test
    void elMensajeDeEstrategiaDesconocidaListaLasValidasEnOrdenFijo() {
        IllegalArgumentException e = assertThrows(IllegalArgumentException.class,
                () -> Configuracion.leer(propiedades("estrategia", "desconocida")));
        assertEquals("estrategia desconocida: desconocida; válidas: "
                + "[aleatoria, contract_net, exhaustiva, idp, idp_adaptado, idp_foco_a_foco, "
                + "ip_anytime, ip_anytime_adaptado, ip_anytime_foco_a_foco, voraz]", e.getMessage());
    }

    @Test
    void rechazaRepartoYHeterogeneidadDesconocidos() {
        assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("reparto", "otro")));
        assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("heterogeneidad", "otra")));
    }

    @Test
    void rechazaUnidadesMenoresQueUno() {
        assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("unidades", "0")));
    }

    @Test
    void rechazaFocosMenoresQueUno() {
        assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("focos", "0")));
    }

    @Test
    void fallosEsUnaProbabilidad() {
        assertEquals(0.1, Configuracion.leer(propiedades("fallos", "0.1")).fallos());
        for (String noValido : new String[] {"-0.1", "1.1", "NaN", "diez"}) {
            assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("fallos", noValido)));
        }
    }

    @Test
    void holguraEsUnFactorPositivo() {
        assertEquals(0.5, Configuracion.leer(propiedades("holgura", "0.5")).holgura());
        for (String noValido : new String[] {"0", "-1", "NaN", "Infinity", "amplia"}) {
            assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("holgura", noValido)));
        }
    }

    @Test
    void grabarSoloAdmiteTrueOFalse() {
        assertEquals(true, Configuracion.leer(propiedades("grabar", "true")).grabar());
        assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("grabar", "si")));
    }

    @Test
    void rechazaNumeroMalEscrito() {
        assertThrows(IllegalArgumentException.class, () -> Configuracion.leer(propiedades("semilla", "siete")));
    }
}
