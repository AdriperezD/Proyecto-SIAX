#import "../plantilla.typ": *

= Experimentos adicionales <anexo-experimentos>

== Estabilidad del reparto con 15 unidades

Este experimento repite el de la @sec-escenario-h3 con 15 unidades y la estrategia voraz, para comprobar si la conclusión sobre H3 se mantiene con más unidades y sin coaliciones óptimas. El resto de valores no cambia: 15 focos, 30 semillas y ninguna avería. La @tab-h3-voraz recoge los resultados.

#figure(
  table(
    columns: (1.2fr, 1.05fr, 1.2fr, 1.05fr, 1.2fr),
    align: (left, center, center, center, center),
    table.header[Criterio][Rondas en el núcleo][Respecto a las que admiten un reparto estable][Unidades con incentivo][Estables dentro de la coalición],
    table.cell(colspan: 5)[_Polivalentes: 262 rondas (en 56 existe algún reparto estable) y 399 repartos_],
    [Igualitario], [31 (11,8 %)], [55,4 %], [7,46], [360 (90,2 %)],
    [Proporcional], [30 (11,5 %)], [53,6 %], [7,47], [358 (89,7 %)],
    [Shapley], [32 (12,2 %)], [57,1 %], [7,44], [365 (91,5 %)],
    table.cell(colspan: 5)[_Especializadas: 212 rondas (en 158 existe algún reparto estable) y 273 repartos_],
    [Igualitario], [18 (8,5 %)], [11,4 %], [5,62], [262 (96,0 %)],
    [Proporcional], [18 (8,5 %)], [11,4 %], [5,62], [262 (96,0 %)],
    [Shapley], [18 (8,5 %)], [11,4 %], [5,61], [271 (99,3 %)],
  ),
  caption: [Estabilidad según el criterio de reparto (15 unidades, 15 focos, estrategia voraz).],
) <tab-h3-voraz>

La conclusión es la misma: Shapley mejora la estabilidad interna, pero no la pertenencia al núcleo. Frente al igualitario, la mejora interna es significativa con unidades especializadas ($p$~=~0,047; efecto 1), en las que Shapley obtiene más repartos estables en 7 semillas y menos en ninguna, pero no con polivalentes ($p$~=~0,13). Ni la pertenencia al núcleo ni las unidades con incentivo cambian de forma significativa ($p$~≥~0,50). Con 15 unidades, la proporción de rondas en el núcleo es bastante menor que con 8. Es coherente con el análisis del Capítulo VII, porque más unidades suponen más sustitutos, aunque al cambiar también la estrategia no se puede atribuir la diferencia solo al número de unidades.

== Error del valor de Shapley aproximado

El valor de Shapley aproximado muestrea órdenes de llegada en lugar de recorrerlos todos. La @tab-error-shapley muestra su error según el número de permutaciones, con 15 unidades polivalentes, 15 focos, la estrategia voraz y 30 semillas. El error es la diferencia media por miembro con el valor exacto, como porcentaje del valor que se reparte.

#figure(
  table(
    columns: (1fr, 1fr, 1fr),
    align: center,
    table.header[Permutaciones][Error medio (%)][Intervalo al 95 %],
    [10], [13,3], [[11,8; 14,9]],
    [100], [4,7], [[4,0; 5,5]],
    [1000], [1,3], [[1,2; 1,5]],
  ),
  caption: [Error del valor de Shapley aproximado.],
) <tab-error-shapley>

El error se divide aproximadamente entre $sqrt(10)$ cada vez que se multiplican por 10 las permutaciones, como corresponde a una media de muestras independientes. Con las 1000 que se usan por defecto es poco más del 1 %.

== Repetición de los experimentos

Las métricas de todas las ejecuciones están en `experimentos/resultados/`, con un CSV por tanda. Proceden de la versión `ab79d3d` del repositorio, salvo las de IDP e IP, que son de la `c03d5dc`, y las de `e1_ip_anytime_adaptado`, de la `7e2bbc2`. Cada tanda sustituye a `resultados/experimentos.csv`, por lo que hay que copiarlo antes de lanzar la siguiente.

Comparación de estrategias (`e1_exhaustiva_u8`, `e1_resto`, `e1_exhaustiva_u15`, `e1_exhaustiva_u25` y `e1_ip_anytime_adaptado`):

#ejemplo[
```
./gradlew experimentos -Pestrategia=exhaustiva -Punidades=8 \
    -Pfocos=5,15,30 -Psemilla=1-20 -Pparalelo=4 -Plimite=300

./gradlew experimentos -Pestrategia=voraz,contract_net,aleatoria \
    -Punidades=8,15,25 -Pfocos=5,15,30 -Psemilla=1-20 \
    -Pparalelo=4 -Plimite=300

./gradlew experimentos -Pestrategia=exhaustiva -Punidades=15 \
    -Pfocos=5,15,30 -Psemilla=1-20 -Plimite=120

./gradlew experimentos -Pestrategia=exhaustiva -Punidades=25 \
    -Pfocos=15 -Psemilla=1-20 -Plimite=120

./gradlew experimentos -Pestrategia=ip_anytime_adaptado \
    -Punidades=8,15,25 -Pfocos=5,15,30 -Psemilla=1-20 \
    -Pparalelo=4 -Plimite=120
```
]

Tiempos y memoria (`tiempos_u8` y `tiempos_u25`), de una en una:

#ejemplo[
```
./gradlew experimentos -Punidades=8 -Pfocos=15 -Psemilla=1-20 \
    -Pestrategia=exhaustiva,voraz,contract_net,aleatoria -Plimite=300

./gradlew experimentos -Punidades=25 -Pfocos=15 -Psemilla=1-20 \
    -Pestrategia=voraz,contract_net,aleatoria -Plimite=300
```
]

Versiones de IDP e IP (`variantes_u8`, `variantes_u15` y `variantes_u25`), también de una en una:

#ejemplo[
```
./gradlew experimentos -Punidades=8 -Pfocos=15 -Psemilla=1-20 -Plimite=120 \
    -Pestrategia=idp,idp_foco_a_foco,idp_adaptado,ip_anytime,\
ip_anytime_foco_a_foco,ip_anytime_adaptado

./gradlew experimentos -Punidades=25 -Pfocos=15 -Psemilla=1-20 -Plimite=120 \
    -Pestrategia=idp_adaptado,ip_anytime_adaptado
```
]

Con 15 unidades se usa el primer comando con `-Punidades=15`. Los perfiles de IP que se guardan en `resultados/perfiles/` están reunidos en `perfiles/variantes_ip.csv`.

Condiciones adversas (`e2_holgura`, `e2_fallos` y `e2_especializadas`). La configuración base es la de `tiempos_u8`. El comando es el mismo, con uno de estos parámetros cada vez:

#ejemplo[
```
./gradlew experimentos -Punidades=8 -Pfocos=15 -Psemilla=1-20 \
    -Pestrategia=exhaustiva,voraz,contract_net,aleatoria \
    -Pparalelo=4 -Plimite=300 -Pholgura=0.5,2

    -Pfallos=0.1,0.3
    -Pheterogeneidad=especializadas
```
]

Estabilidad del reparto (`h3_u8` y `h3_u15`) y error del valor de Shapley aproximado (`shapley_aproximado`):

#ejemplo[
```
./gradlew experimentos -Pestrategia=exhaustiva -Punidades=8 -Pfocos=15 \
    -Preparto=igualitario,proporcional,shapley \
    -Pheterogeneidad=polivalentes,especializadas -Psemilla=1-30

./gradlew experimentos -Pestrategia=voraz -Punidades=15 -Pfocos=15 \
    -Preparto=igualitario,proporcional,shapley \
    -Pheterogeneidad=polivalentes,especializadas -Psemilla=1-30

./gradlew experimentos -Pestrategia=voraz -Punidades=15 -Pfocos=15 \
    -Preparto=shapley_aproximado -Ppermutaciones=10,100,1000 \
    -Psemilla=1-30
```
]

De las 1670 ejecuciones de la versión `ab79d3d`, una se interrumpió por un error de concurrencia interno de CArtAgO y se repitió. Una ejecución interrumpida no exporta métricas, por lo que no afecta a los resultados. Otras 8, todas de la exhaustiva con 25 unidades, superaron el límite de tiempo. De las 280 de IDP e IP, lo superaron 9: 4 de IP original con 15 unidades y 5 de IDP adaptado con 25. Las 40 de las versiones originales con 25 unidades se lanzaron antes, con la versión `81f99d0`, y no terminó ninguna, por lo que no tienen CSV.

Las 180 ejecuciones de `e1_ip_anytime_adaptado` terminaron todas. Se añadieron al final, en otro equipo y varias a la vez, por lo que sus tiempos y su memoria no se usan en ninguna tabla. El resto de métricas no depende del equipo: las 60 ejecuciones con 15 focos, que también están en `variantes_u8`, `variantes_u15` y `variantes_u25`, dan exactamente los mismos valores.

Las figuras y las pruebas estadísticas del Capítulo VII se obtienen con estos comandos, desde `experimentos/resultados/`:

#ejemplo[
```
uv run ../analizar.py e1_exhaustiva_u8.csv e1_resto.csv \
    e1_exhaustiva_u15.csv --salida analisis/e1
uv run ../analizar.py e1_exhaustiva_u8.csv e1_resto.csv \
    e1_exhaustiva_u15.csv e1_ip_anytime_adaptado.csv \
    --salida analisis/e1_figuras
uv run ../analizar.py tiempos_u8.csv tiempos_u25.csv \
    e1_exhaustiva_u15.csv e1_exhaustiva_u25.csv \
    variantes_u8.csv variantes_u15.csv variantes_u25.csv \
    --salida analisis/idp_ip
uv run ../analizar.py --perfiles perfiles --salida analisis/perfiles
uv run ../analizar.py tiempos_u8.csv e2_holgura.csv --salida analisis/holgura
uv run ../analizar.py tiempos_u8.csv e2_holgura.csv \
    --comparar holgura --eje estrategia --salida analisis/holgura_base
uv run ../analizar.py h3_u8.csv --comparar reparto \
    --eje heterogeneidad --salida analisis/h3_u8
```
]

Del primero salen las pruebas de la comparación de estrategias y del segundo, sus figuras, que incluyen IP adaptado. El tercero y el cuarto corresponden a H1 y H2. El quinto compara las estrategias en cada condición y el sexto, cada condición con la base. Con las averías y la heterogeneidad se hace igual.
