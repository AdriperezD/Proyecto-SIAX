# /// script
# requires-python = ">=3.12"
# dependencies = ["matplotlib==3.11.2", "numpy==2.5.5", "pandas==3.1.2", "scipy==1.18.1"]
# ///
"""Estadísticas y figuras de los experimentos, a partir de los CSV de totales. El uso está en el README."""

import argparse
from itertools import combinations
from pathlib import Path

import matplotlib
import numpy as np
import pandas as pd
from scipy import stats

matplotlib.use("Agg")
import matplotlib.pyplot as plt

SEMILLAS_MINIMAS = 20
PARAMETROS = ["estrategia", "reparto", "permutaciones", "heterogeneidad", "unidades", "focos", "fallos", "holgura"]

# Métricas por ejecución: nombre, etiqueta y función que la calcula. Las medias por ronda o por reparto se obtienen de las
# sumas del CSV; si el divisor es 0, la ejecución no tiene esa medida.
METRICAS = {
    "porcentaje_valor": ("Valor conseguido (%)", lambda d: 100 * d.valor_total / d.valor_focos),
    "porcentaje_resueltos": ("Focos resueltos en plazo (%)", lambda d: 100 * d.focos_resueltos / d.focos),
    "ratio_optimo": ("Ratio respecto al óptimo de la ronda", lambda d: d.suma_ratio_optimo / d.rondas_con_optimo),
    "rondas_sin_optimo": ("Rondas de óptimo desconocido", lambda d: d.rondas_sin_optimo),
    "ms_enumeracion": ("Enumeración por ronda (ms)", lambda d: d.ms_enumeracion / d.rondas),
    "ms_busqueda": ("Búsqueda por ronda (ms)", lambda d: d.ms_busqueda / d.rondas),
    "ms_primera_solucion": ("Primera solución por ronda (ms)", lambda d: d.ms_primera_solucion / d.rondas),
    "kib_busqueda": ("Memoria de la mayor búsqueda (KiB)", lambda d: d.bytes_busqueda_maximo / 1024),
    "mensajes": ("Mensajes", lambda d: d.mensajes),
    "bytes_por_mensaje": ("Tamaño medio de los mensajes (bytes)", lambda d: d.bytes_mensajes / d.mensajes),
    "obligaciones_incumplidas": ("Obligaciones incumplidas", lambda d: d.obligaciones_incumplidas),
    "porcentaje_nucleo": ("Rondas en el núcleo (%)", lambda d: 100 * d.rondas_en_nucleo / d.rondas_con_reparto),
    "porcentaje_nucleo_posible": ("Rondas en el núcleo, si no está vacío (%)",
                                  lambda d: 100 * d.rondas_en_nucleo / d.rondas_con_nucleo_no_vacio),
    "unidades_con_incentivo": ("Unidades con incentivo por ronda", lambda d: d.unidades_con_incentivo / d.rondas_con_reparto),
    "incentivo_maximo": ("Incentivo máximo", lambda d: d.incentivo_maximo.where(d.rondas_con_reparto > 0)),
    "porcentaje_nucleo_interno": ("Repartos estables dentro de la coalición (%)",
                                  lambda d: 100 * d.repartos_en_nucleo_interno / d.focos_resueltos),
    "gini": ("Índice de Gini", lambda d: d.suma_gini / (d.focos_resueltos - d.repartos_con_pago_negativo)),
    "error_shapley": ("Error de Shapley", lambda d: d.suma_error_shapley / d.focos_resueltos),
}
LOGARITMICAS = {"ms_enumeracion", "ms_busqueda", "ms_primera_solucion", "kib_busqueda"}

# Cada opción conserva su color y su marcador en todas las figuras, aunque falten otras.
ORDEN = {
    "estrategia": ["exhaustiva", "voraz", "contract_net", "aleatoria", "idp", "ip_anytime"],
    "reparto": ["igualitario", "proporcional", "shapley", "shapley_aproximado"],
    "heterogeneidad": ["polivalentes", "especializadas"],
}
COLORES = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17"]
MARCADORES = ["o", "s", "^", "D", "v", "P"]


def leer(ficheros):
    """Reúne los CSV. Los que no tienen las mismas columnas son de versiones distintas y no se pueden mezclar."""
    tablas = [pd.read_csv(f) for f in ficheros]
    for f, t in zip(ficheros, tablas):
        if list(t.columns) != list(tablas[0].columns):
            raise SystemExit(f"{f} no tiene las mismas columnas que {ficheros[0]}: son de versiones distintas del sistema")
    datos = pd.concat(tablas, ignore_index=True)
    claves = [p for p in PARAMETROS if p in datos] + ["semilla"]
    repetidas = datos[datos.duplicated(claves)]
    if not repetidas.empty:
        raise SystemExit(f"hay ejecuciones repetidas:\n{repetidas[claves].to_string(index=False)}")
    return datos


def calcular_metricas(datos):
    """Añade a los parámetros las métricas que se pueden calcular con las columnas que hay."""
    tabla = datos[[p for p in PARAMETROS if p in datos] + ["semilla"]].copy()
    for nombre, (_, funcion) in METRICAS.items():
        try:
            tabla[nombre] = funcion(datos).replace([np.inf, -np.inf], np.nan)
        except AttributeError as e:
            print(f"Aviso: no se calcula {nombre}, falta la columna {e.name}")
    return tabla


def resumir(valores):
    """Media con su intervalo de confianza al 95 % según la t de Student."""
    v = valores.dropna()
    n = len(v)
    media, desviacion = v.mean(), v.std()
    margen = stats.t.ppf(0.975, n - 1) * desviacion / np.sqrt(n) if n > 1 else np.nan
    return pd.Series({"n": n, "media": media, "ic95_inferior": media - margen, "ic95_superior": media + margen,
                      "desviacion": desviacion, "mediana": v.median()})


def comparar(a, b):
    """Wilcoxon pareado de dos series indexadas por semilla, y correlación biserial por rangos como tamaño del efecto."""
    pares = pd.concat([a, b], axis=1, join="inner").dropna()
    diferencias = pares.iloc[:, 0] - pares.iloc[:, 1]
    # Las diferencias debidas al redondeo son empates.
    diferencias[np.isclose(pares.iloc[:, 0], pares.iloc[:, 1], rtol=1e-9, atol=1e-12)] = 0
    distintas = diferencias[diferencias != 0]
    p, efecto = np.nan, np.nan
    if len(pares) > 0:
        p, efecto = 1.0, 0.0
    if len(distintas) > 0:
        p = stats.wilcoxon(distintas).pvalue
        rangos = stats.rankdata(distintas.abs())
        efecto = (rangos * np.sign(distintas)).sum() / rangos.sum()
    return pd.Series({"n": len(pares), "empates": len(pares) - len(distintas), "diferencia_media": diferencias.mean(),
                      "p": p, "efecto": efecto})


def corregir_holm(p):
    """Valores p corregidos con el método de Holm. Los que no existen no cuentan."""
    corregidos = pd.Series(np.nan, index=p.index)
    ordenados = p.dropna().sort_values()
    m = len(ordenados)
    corregidos[ordenados.index] = np.minimum(1, np.maximum.accumulate(ordenados.to_numpy() * (m - np.arange(m))))
    return corregidos


def ordenar(factor, valores):
    """Opciones de un parámetro, en su orden fijo si lo tiene."""
    orden = ORDEN.get(factor, [])
    return sorted(set(valores), key=lambda v: (orden.index(v), "") if v in orden else (len(orden), v))


def agrupar(tabla, claves):
    """Grupos con los mismos valores en las claves, como pares (diccionario de valores, filas)."""
    if not claves:
        return [({}, tabla)]
    return [(dict(zip(claves, valores)), g) for valores, g in tabla.groupby(claves)]


def tabla_resumen(tabla, metricas):
    parametros = [p for p in PARAMETROS if p in tabla]
    return pd.DataFrame([{**config, "metrica": m, **resumir(g[m])}
                         for config, g in agrupar(tabla, parametros) for m in metricas])


def tabla_comparaciones(tabla, metricas, factor):
    resto = [p for p in PARAMETROS if p in tabla and p != factor]
    filas = []
    for config, g in agrupar(tabla, resto):
        for m in metricas:
            series = {o: s.set_index("semilla")[m] for o, s in g.groupby(factor)}
            pares = pd.DataFrame([{**config, "metrica": m, "a": a, "b": b, **comparar(series[a], series[b])}
                                  for a, b in combinations(ordenar(factor, series), 2)])
            if not pares.empty:
                pares.insert(pares.columns.get_loc("p") + 1, "p_holm", corregir_holm(pares["p"]))
                filas.append(pares)
    return pd.concat(filas, ignore_index=True) if filas else pd.DataFrame()


def avisar(tabla, factor):
    """Avisa de las configuraciones con pocas ejecuciones y de las que no tienen las mismas semillas que las demás."""
    resto = [p for p in PARAMETROS if p in tabla and p != factor]
    variables = [p for p in resto if tabla[p].nunique() > 1]
    for config, g in agrupar(tabla, resto):
        todas = set(g.semilla)
        for opcion, s in g.groupby(factor):
            nombre = ", ".join([str(opcion)] + [f"{v}={config[v]}" for v in variables])
            if len(s) < SEMILLAS_MINIMAS:
                print(f"Aviso: {nombre}: {len(s)} ejecuciones, menos de {SEMILLAS_MINIMAS}")
            if faltan := sorted(todas - set(s.semilla)):
                print(f"Aviso: {nombre}: faltan las semillas {faltan}; su media no es comparable con las demás")


def dibujar(resumen, metrica, factor, eje, destino):
    """Media e intervalo de cada opción del factor según el eje, con un panel por combinación del resto de parámetros."""
    datos = resumen[(resumen.metrica == metrica) & (resumen.n > 0)]
    variables = [p for p in PARAMETROS if p in datos and p not in (factor, eje) and datos[p].nunique() > 1]
    paneles = agrupar(datos, variables)
    columnas = min(3, len(paneles))
    filas = -(-len(paneles) // columnas)
    figura, ejes = plt.subplots(filas, columnas, figsize=(max(4.2, 2.9 * columnas), 2.5 * filas + 0.6),
                                sharey=True, squeeze=False, layout="constrained")
    opciones = ordenar(factor, datos[factor])
    fijas = ORDEN.get(factor, opciones)
    posiciones = ordenar(eje, datos[eje])
    for ax, (config, g) in zip(ejes.flat, paneles):
        for i, opcion in enumerate(opciones):
            s = g[g[factor] == opcion]
            x = s[eje].map(posiciones.index) + (i - (len(opciones) - 1) / 2) * 0.6 / len(opciones)
            k = fijas.index(opcion) % len(COLORES)
            ax.errorbar(x, s.media, yerr=[s.media - s.ic95_inferior, s.ic95_superior - s.media], fmt=MARCADORES[k],
                        color=COLORES[k], markersize=6, linewidth=1.5, capsize=2.5, label=str(opcion).replace("_", " "))
        ax.set_xticks(range(len(posiciones)), posiciones)
        ax.set_xlim(-0.5, len(posiciones) - 0.5)
        ax.set_xlabel("" if eje == factor else eje.capitalize())
        ax.set_title(", ".join(f"{k}: {v}" for k, v in config.items()), fontsize=9)
        ax.grid(axis="y", color="#e4e4e4", linewidth=0.7)
        ax.set_axisbelow(True)
        ax.spines[["top", "right"]].set_visible(False)
        if metrica in LOGARITMICAS and (datos.media > 0).all():
            ax.set_yscale("log")
    for ax in list(ejes.flat)[len(paneles):]:
        ax.set_visible(False)
    figura.supylabel(METRICAS[metrica][0], fontsize=9)
    if len(opciones) > 1 and eje != factor:
        marcas = {t: m for ax in ejes.flat for m, t in zip(*ax.get_legend_handles_labels())}
        nombres = [str(o).replace("_", " ") for o in opciones]
        figura.legend([marcas[t] for t in nombres], nombres, loc="outside upper center", ncols=min(4, len(nombres)),
                      frameon=False, fontsize=9)
    # Sin fecha, para que repetir el análisis dé exactamente el mismo fichero.
    figura.savefig(destino, metadata={"Date": None})
    plt.close(figura)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", nargs="+", type=Path, help="CSV de totales, como resultados/experimentos.csv")
    parser.add_argument("--comparar", default="estrategia", choices=PARAMETROS, help="parámetro cuyas opciones se comparan")
    parser.add_argument("--eje", choices=PARAMETROS, help="eje horizontal; por defecto, el primer número que varía")
    parser.add_argument("--salida", type=Path, default=Path("resultados/analisis"))
    args = parser.parse_args()

    datos = leer(args.csv)
    for p in {args.comparar, args.eje} - {None}:
        if p not in datos:
            raise SystemExit(f"los CSV no tienen la columna {p}")
    tabla = calcular_metricas(datos)
    metricas = [m for m in METRICAS if m in tabla and tabla[m].notna().any()]
    avisar(tabla, args.comparar)
    varian = [p for p in PARAMETROS if p in tabla and p != args.comparar and tabla[p].nunique() > 1]
    eje = args.eje or next((p for p in varian if pd.api.types.is_numeric_dtype(tabla[p])), args.comparar)

    args.salida.mkdir(parents=True, exist_ok=True)
    resumen = tabla_resumen(tabla, metricas)
    comparaciones = tabla_comparaciones(tabla, metricas, args.comparar)
    for nombre, t in (("resumen", resumen), ("comparaciones", comparaciones)):
        t.astype({c: int for c in ("n", "empates") if c in t}).to_csv(args.salida / f"{nombre}.csv", index=False)
    plt.rcParams.update({"font.size": 9, "svg.hashsalt": "rescate", "axes.edgecolor": "#9c9c9c"})
    for m in metricas:
        # Una métrica que vale lo mismo en todas las ejecuciones no necesita figura.
        if tabla[m].nunique() > 1:
            dibujar(resumen, m, args.comparar, eje, args.salida / f"{m}.svg")
    print(f"{len(tabla)} ejecuciones analizadas en {args.salida}")


if __name__ == "__main__":
    main()
