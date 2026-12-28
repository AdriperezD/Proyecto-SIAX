# /// script
# requires-python = ">=3.12"
# dependencies = ["matplotlib==3.11.2", "numpy==2.5.5", "pandas==3.1.2", "scipy==1.18.1"]
# ///
"""Comprueba los cálculos de analizar.py con casos resueltos a mano."""

import unittest

import numpy as np
import pandas as pd

from analizar import calcular_metricas, comparar, corregir_holm, resumir, tabla_comparaciones


class AnalizarTest(unittest.TestCase):

    def test_intervalo_de_confianza(self):
        # Media 3, desviación raíz de 2,5 y t(0,975; 4) = 2,776.
        r = resumir(pd.Series([1, 2, 3, 4, 5, np.nan]))
        self.assertEqual(5, r.n)
        self.assertAlmostEqual(3 - 1.9632, r.ic95_inferior, places=3)
        self.assertAlmostEqual(3 + 1.9632, r.ic95_superior, places=3)

    def test_wilcoxon_empareja_por_semilla(self):
        # Todas las diferencias son positivas: p exacto 2 / 2^6. La semilla 9 solo está en una serie.
        a = pd.Series([11, 22, 33, 44, 55, 66, 0], index=[1, 2, 3, 4, 5, 6, 9])
        b = pd.Series([60, 50, 40, 30, 20, 10], index=[6, 5, 4, 3, 2, 1])
        r = comparar(a, b)
        self.assertEqual((6, 0), (r.n, r.empates))
        self.assertAlmostEqual(2 / 2 ** 6, r.p)
        self.assertEqual(1, r.efecto)
        self.assertEqual(-1, comparar(b, a).efecto)

    def test_efecto_con_diferencias_de_distinto_signo_y_empates(self):
        # Diferencias 1, -2, 3 y 0: rangos 1, 2 y 3, así que el efecto es (1 - 2 + 3) / 6.
        r = comparar(pd.Series([1, 0, 3, 5]), pd.Series([0, 2, 0, 5]))
        self.assertEqual((4, 1), (r.n, r.empates))
        self.assertAlmostEqual(1 / 3, r.efecto)

    def test_series_iguales_no_se_distinguen(self):
        r = comparar(pd.Series([0.1 + 0.2, 1]), pd.Series([0.3, 1]))
        self.assertEqual((1, 0, 2), (r.p, r.efecto, r.empates))

    def test_holm(self):
        p = corregir_holm(pd.Series([0.04, 0.01, np.nan, 0.03]))
        np.testing.assert_allclose([0.06, 0.03, np.nan, 0.06], p)

    def test_una_ejecucion_sin_medidas_no_cuenta_como_cero(self):
        datos = pd.DataFrame({"estrategia": ["voraz"] * 2, "semilla": [1, 2], "suma_ratio_optimo": [1.5, 0.0],
                              "rondas_con_optimo": [2, 0]})
        np.testing.assert_allclose([0.75, np.nan], calcular_metricas(datos).ratio_optimo)

    def test_solo_compara_ejecuciones_de_la_misma_configuracion(self):
        tabla = pd.DataFrame([{"estrategia": e, "unidades": u, "semilla": s, "mensajes": u + s + (e == "voraz")}
                              for e in ("voraz", "aleatoria") for u in (8, 15) for s in range(6)])
        c = tabla_comparaciones(tabla, ["mensajes"], "estrategia")
        self.assertEqual([8, 15], list(c.unidades))
        self.assertEqual([6, 6], list(c.n))
        self.assertEqual([1, 1], list(c.diferencia_media))


if __name__ == "__main__":
    unittest.main()
