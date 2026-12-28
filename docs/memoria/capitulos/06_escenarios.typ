#import "../plantilla.typ": *

= Escenarios experimentales <cap-escenarios>

== Configuración

=== Hardware

=== Software y versiones

== Escenario 1

=== Hipótesis

=== Variables

=== Métricas

== Escenario 2

=== Hipótesis

=== Variables

=== Métricas

== Escenario 3: estabilidad del reparto <sec-escenario-h3>

=== Hipótesis

Este escenario contrasta H3: el reparto según el valor de Shapley pertenece al núcleo con más frecuencia que el igualitario y reduce el número de unidades con incentivo para desviarse.

=== Variables

- *Criterio de reparto* (variable que se compara): igualitario, proporcional y Shapley exacto.
- *Heterogeneidad*: unidades polivalentes y especializadas.
- *Valores fijos*: 8 unidades, 15 focos, estrategia exhaustiva y ninguna avería. Se usa la estrategia exhaustiva porque un reparto solo puede estar en el núcleo si la estructura de coaliciones es óptima. Así, la inestabilidad no se debe a haber formado coaliciones peores.
- *Repeticiones*: 30 semillas por configuración, 180 ejecuciones en total.

El criterio de reparto no influye en qué coaliciones se forman. Por eso, con la misma semilla, los tres criterios se aplican exactamente a las mismas coaliciones y se pueden comparar por pares. El Anexo C repite el experimento con 15 unidades y la estrategia voraz.

=== Métricas

Se usan las definidas en el Capítulo II: rondas cuyo reparto está en el núcleo, rondas en las que existe algún reparto estable, unidades con incentivo para desviarse, incentivo máximo, estabilidad interna e índice de Gini. Solo cuentan las rondas con algún foco resuelto, porque en las demás no hay nada que repartir.

La estabilidad interna no formaba parte del diseño inicial. Se añadió después de ver que las primeras mediciones no apoyaban H3, para averiguar la causa. Sirve, por tanto, para explicar el resultado, no para contrastar la hipótesis.
