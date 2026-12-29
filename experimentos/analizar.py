# /// script
# requires-python = ">=3.12"
# dependencies = ["matplotlib==3.11.2", "numpy==2.5.5", "pandas==3.1.2", "scipy==1.18.1"]
# ///
"""Estadísticas y figuras de los experimentos, a partir de los CSV de totales y de perfiles. El uso está en el README."""

import argparse
import re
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

# Cada opción conserva su color y su marcador en todas las figuras, aunque falten otras. Las variantes de IDP comparten
# color, igual que las de IP, y se distinguen por el marcador.
ORDEN = {
    "estrategia": ["exhaustiva", "voraz", "contract_net", "aleatoria", "idp", "ip_anytime",
                   "idp_foco_a_foco", "idp_adaptado", "ip_anytime_foco_a_foco", "ip_anytime_adaptado"],
    "reparto": ["igualitario", "proporcional", "shapley", "shapley_aproximado"],
    "heterogeneidad": ["polivalentes", "especializadas"],
}
COLORES = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#ee7fac", "#ee7fac", "#008a17", "#008a17"]
MARCADORES = ["o", "s", "^", "D", "v", "P", "<", ">", "X", "*"]

# Estrategias cuya solución final es el óptimo de la ronda: solo en ellas el perfil mide la calidad respecto a él.
EXACTAS = ["exhaustiva", "idp", "ip_anytime", "idp_adaptado", "ip_anytime_adaptado"]
TRAZOS = ["-", "--", "-.", ":", ":"]
# H2: el 90 % del óptimo en menos del 5 % del tiempo de búsqueda.
CALIDAD_H2 = 90
TIEMPO_H2 = 5
METRICAS_PERFIL = ["porcentaje_rondas_h2", "porcentaje_tiempo_ronda", "porcentaje_tiempo_total"]
# Porcentajes del tiempo de búsqueda en los que se dibuja el perfil.
TIEMPOS = np.geomspace(0.1, 100, 200)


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


def leer_perfiles(carpeta):
    """Reúne los perfiles de las estrategias exactas. Los parámetros se obtienen del nombre de la ejecución."""
    ficheros = sorted(carpeta.glob("*.csv"))
    if not ficheros:
        raise SystemExit(f"no hay ningún CSV en {carpeta}")
    datos = pd.concat([pd.read_csv(f) for f in ficheros], ignore_index=True)
    datos = datos[datos.estrategia.isin(EXACTAS)]
    if datos.empty:
        raise SystemExit(f"en {carpeta} no hay perfiles de ninguna estrategia exacta: {', '.join(EXACTAS)}")
    nombre = re.compile(r"_(?P<reparto>[a-z_]+)_(?P<heterogeneidad>[a-z]+)_s-?\d+_u(?P<unidades>\d+)_f(?P<focos>\d+)"
                        r"_m(?P<permutaciones>\d+)_p(?P<fallos>[^_]+)_h(?P<holgura>[^_]+)")
    parametros = {}
    for ejecucion, estrategia in datos[["ejecucion_id", "estrategia"]].drop_duplicates().itertuples(index=False):
        partes = nombre.fullmatch(ejecucion.removeprefix(estrategia))
        if not partes:
            raise SystemExit(f"nombre de ejecución no reconocido: {ejecucion}")
        parametros[ejecucion] = {c: v if c in ("reparto", "heterogeneidad") else float(v) if c in ("fallos", "holgura")
                                 else int(v) for c, v in partes.groupdict().items()}
    return datos.join(pd.DataFrame.from_dict(parametros, orient="index"), on="ejecucion_id")


def calcular_perfiles(datos):
    """
    Resume cada ejecución: H2 medida en cada ronda y sobre el tiempo total, y calidad media de sus rondas en cada uno
    de los TIEMPOS. No cuentan las rondas en las que no se podía atender ningún foco.
    """
    claves = [p for p in PARAMETROS if p in datos] + ["semilla"]
    filas, curvas = [], []
    for config, ejecucion in agrupar(datos, claves):
        porcentajes, calidades, ms_hasta, ms_total = [], [], 0, 0
        for _, ronda in ejecucion.groupby("formacion"):
            final, total = ronda.valor.iloc[-1], ronda.ms_busqueda.iloc[0]
            if final == 0:
                continue
            # Los tiempos son medianas de varias repeticiones, así que el de la última solución puede superar al total.
            ms = ronda.ms.clip(upper=total).to_numpy()
            calidad = 100 * ronda.valor.to_numpy() / final
            hasta = ms[np.argmax(calidad >= CALIDAD_H2)]
            ms_hasta += hasta
            ms_total += total
            porcentajes.append(100 * hasta / total)
            encontradas = np.searchsorted(100 * (ms / total), TIEMPOS, side="right")
            calidades.append(np.concatenate([[0], calidad])[encontradas])
        if porcentajes:
            filas.append({**config, "porcentaje_rondas_h2": 100 * np.mean(np.array(porcentajes) < TIEMPO_H2),
                          "porcentaje_tiempo_ronda": np.mean(porcentajes), "porcentaje_tiempo_total": 100 * ms_hasta / ms_total})
            curvas.append(np.mean(calidades, axis=0))
    return pd.DataFrame(filas), np.array(curvas)


def dibujar_perfiles(tabla, curvas, destino):
    """Calidad media de la mejor solución según el tiempo de búsqueda, con un panel por configuración."""
    variables = [p for p in PARAMETROS if p in tabla and p != "estrategia" and tabla[p].nunique() > 1]
    paneles = agrupar(tabla, variables)
    columnas = min(3, len(paneles))
    filas = -(-len(paneles) // columnas)
    figura, ejes = plt.subplots(filas, columnas, figsize=(max(4.2, 2.9 * columnas), 2.5 * filas + 0.6),
                                sharex=True, sharey=True, squeeze=False, layout="constrained")
    opciones = ordenar("estrategia", tabla.estrategia)
    lineas = {}
    for ax, (config, g) in zip(ejes.flat, paneles):
        ax.axhline(CALIDAD_H2, color="#9c9c9c", linewidth=0.8, linestyle=":")
        ax.axvline(TIEMPO_H2, color="#9c9c9c", linewidth=0.8, linestyle=":")
        for opcion in opciones:
            suyas = curvas[(g.index[g.estrategia == opcion])]
            if len(suyas) > 0:
                k = ORDEN["estrategia"].index(opcion)
                lineas[opcion], = ax.plot(TIEMPOS, suyas.mean(axis=0), color=COLORES[k], linewidth=2,
                                          linestyle=TRAZOS[EXACTAS.index(opcion)])
        ax.set_xscale("log")
        ax.set_xticks([0.1, 1, TIEMPO_H2, 100], ["0,1", "1", str(TIEMPO_H2), "100"])
        ax.set_xticks([], minor=True)
        ax.set_yticks([0, 25, 50, 75, CALIDAD_H2, 100])
        ax.set_title(", ".join(f"{k}: {v}" for k, v in config.items()), fontsize=9)
        ax.spines[["top", "right"]].set_visible(False)
    for ax in list(ejes.flat)[len(paneles):]:
        ax.set_visible(False)
    figura.supxlabel("Tiempo de búsqueda (%)", fontsize=9)
    figura.supylabel("Calidad respecto al óptimo (%)", fontsize=9)
    figura.legend([lineas[o] for o in opciones], [o.replace("_", " ") for o in opciones], loc="outside upper center",
                  ncols=min(3, len(opciones)), frameon=False, fontsize=9)
    figura.savefig(destino, metadata={"Date": None})
    plt.close(figura)


def analizar_perfiles(carpeta, salida):
    tabla, curvas = calcular_perfiles(leer_perfiles(carpeta))
    if tabla.empty:
        raise SystemExit(f"en {carpeta} no hay ninguna ronda con focos atendibles")
    avisar(tabla, "estrategia")
    tabla_resumen(tabla, METRICAS_PERFIL).astype({"n": int}).to_csv(salida / "resumen_perfiles.csv", index=False)
    dibujar_perfiles(tabla, curvas, salida / "perfil_anytime.svg")
    print(f"{len(tabla)} perfiles analizados en {salida}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", nargs="*", type=Path, help="CSV de totales, como resultados/experimentos.csv")
    parser.add_argument("--perfiles", type=Path, help="carpeta con los perfiles anytime, como resultados/perfiles")
    parser.add_argument("--comparar", default="estrategia", choices=PARAMETROS, help="parámetro cuyas opciones se comparan")
    parser.add_argument("--eje", choices=PARAMETROS, help="eje horizontal; por defecto, el primer número que varía")
    parser.add_argument("--salida", type=Path, default=Path("resultados/analisis"))
    args = parser.parse_args()
    if not args.csv and not args.perfiles:
        parser.error("hay que indicar algún CSV de totales o --perfiles")
    args.salida.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update({"font.size": 9, "svg.hashsalt": "rescate", "axes.edgecolor": "#9c9c9c"})
    if args.csv:
        analizar_totales(args)
    if args.perfiles:
        analizar_perfiles(args.perfiles, args.salida)


def analizar_totales(args):
    datos = leer(args.csv)
    for p in {args.comparar, args.eje} - {None}:
        if p not in datos:
            raise SystemExit(f"los CSV no tienen la columna {p}")
    tabla = calcular_metricas(datos)
    metricas = [m for m in METRICAS if m in tabla and tabla[m].notna().any()]
    avisar(tabla, args.comparar)
    varian = [p for p in PARAMETROS if p in tabla and p != args.comparar and tabla[p].nunique() > 1]
    eje = args.eje or next((p for p in varian if pd.api.types.is_numeric_dtype(tabla[p])), args.comparar)

    resumen = tabla_resumen(tabla, metricas)
    comparaciones = tabla_comparaciones(tabla, metricas, args.comparar)
    for nombre, t in (("resumen", resumen), ("comparaciones", comparaciones)):
        t.astype({c: int for c in ("n", "empates") if c in t}).to_csv(args.salida / f"{nombre}.csv", index=False)
    for m in metricas:
        # Una métrica que vale lo mismo en todas las ejecuciones no necesita figura.
        if tabla[m].nunique() > 1:
            dibujar(resumen, m, args.comparar, eje, args.salida / f"{m}.svg")
    print(f"{len(tabla)} ejecuciones analizadas en {args.salida}")


if __name__ == "__main__":
    main()
