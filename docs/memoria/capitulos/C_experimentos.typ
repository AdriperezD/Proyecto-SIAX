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

La conclusión es la misma: Shapley mejora la estabilidad interna, pero no la pertenencia al núcleo. Con 15 unidades, la proporción de rondas en el núcleo es bastante menor que con 8. Es coherente con el análisis del Capítulo VII, porque más unidades suponen más sustitutos, aunque al cambiar también la estrategia no se puede atribuir la diferencia solo al número de unidades.

== Repetición de los experimentos

Los dos experimentos sobre H3 se obtienen con estos comandos:

#ejemplo[
```
./gradlew experimentos -Pestrategia=exhaustiva -Punidades=8 -Pfocos=15 \
    -Preparto=igualitario,proporcional,shapley \
    -Pheterogeneidad=polivalentes,especializadas -Psemilla=1-30

./gradlew experimentos -Pestrategia=voraz -Punidades=15 -Pfocos=15 \
    -Preparto=igualitario,proporcional,shapley \
    -Pheterogeneidad=polivalentes,especializadas -Psemilla=1-30
```
]

De las 360 ejecuciones, una se interrumpió por un error de concurrencia interno de CArtAgO y se repitió. Una ejecución interrumpida no exporta métricas, por lo que no afecta a los resultados.
