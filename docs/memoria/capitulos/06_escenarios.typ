#import "../plantilla.typ": *

= Escenarios experimentales <cap-escenarios>

Este capítulo define los experimentos con los que se evalúa el sistema: el equipo y las versiones utilizadas y, para cada escenario, qué se quiere comprobar, qué se varía y qué se mide. Los comandos para repetirlos están en el Anexo C.

== Configuración

=== Hardware

Todas las medidas de tiempo se han tomado en un mismo portátil, con procesador AMD Ryzen 7 5700U (8 núcleos y 16 hilos) y 14 GiB de memoria disponible para el sistema, con el perfil de energía en modo de ahorro. Los tiempos absolutos dependen de este equipo, por lo que solo interesan las diferencias entre estrategias. El resto de métricas no depende de la máquina, porque todo el azar procede de la semilla y el tiempo de cómputo no consume tiempo de simulación.

=== Software y versiones

#figure(
  table(
    columns: (1fr, 1fr),
    table.header[Componente][Versión],
    [Sistema operativo], [Omarchy (Arch Linux), núcleo Linux 7.3.10],
    [Java], [OpenJDK 21.0.13],
    [Gradle (_wrapper_)], [9.7.1],
    [JaCaMo], [1.3.1],
    [Jason], [3.3.2],
    [CArtAgO], [3.1],
    [Moise], [1.1],
    [NPL], [0.6.1],
  ),
  caption: [Versiones del software utilizado.],
) <tab-versiones>

== Escenario 1: comparación de estrategias <sec-escenario-estrategias>

=== Hipótesis

Este escenario compara la calidad y el coste de las estrategias, y es el que debe contrastar H1 y H2. Con las cuatro estrategias disponibles se comprueban tres expectativas del diseño (@tab-tecnicas): que la exhaustiva deja de ser viable al crecer la instancia, que la voraz se acerca al óptimo con un coste mucho menor y que Contract Net prescinde del centro a cambio de más mensajes.

#pendiente[Contraste de H1 y H2. Faltan IDP e IP _anytime_, que hay que añadir a este escenario con las mismas semillas.]

=== Variables

- *Estrategia* (variable que se compara): exhaustiva, voraz, Contract Net y aleatoria.
- *Número de unidades*: 8, 15 y 25. La exhaustiva se ejecuta con 8 y con 15; en este último caso, con un límite de 120 segundos por ejecución, para medir en cuántas termina.
- *Número de focos*: 5, 15 y 30.
- *Valores fijos*: unidades polivalentes, reparto igualitario, holgura 1 y ninguna avería.
- *Repeticiones*: 10 semillas por configuración.

Los tiempos y la memoria se miden aparte, con 15 focos y una sola ejecución a la vez, para que las ejecuciones no compitan por el procesador: con 8 unidades y las cuatro estrategias (10 semillas), y con 25 unidades sin la exhaustiva (5 semillas).

=== Métricas

Porcentaje del valor total de los focos que se consigue, porcentaje de focos resueltos en plazo, ratio respecto al óptimo de cada ronda, tiempo de enumeración y de búsqueda, tiempo hasta la primera solución, memoria de la búsqueda, y número y tamaño de los mensajes. Se definen en el Capítulo IV.

== Escenario 2: condiciones adversas <sec-escenario-adversas>

=== Hipótesis

Este escenario no contrasta ninguna de las tres hipótesis, sino que comprueba si las diferencias entre estrategias se mantienen cuando empeoran las condiciones. Se espera que los plazos más ajustados, las averías y las unidades especializadas reduzcan el valor obtenido con cualquier estrategia.

=== Variables

Se parte de una configuración base de 8 unidades polivalentes, 15 focos, holgura 1 y ninguna avería, y se cambia un solo factor cada vez:

- *Holgura de los plazos*: 0,5 y 2.
- *Probabilidad de avería en cada viaje*: 0,1 y 0,3.
- *Heterogeneidad*: unidades especializadas.

Se comparan las cuatro estrategias con las mismas 10 semillas. Cambiar un factor no altera los demás datos del escenario, por lo que cada ejecución se puede comparar con la de su misma semilla en la configuración base.

=== Métricas

Porcentaje del valor total que se consigue, porcentaje de focos resueltos en plazo y obligaciones incumplidas.

== Escenario 3: estabilidad del reparto <sec-escenario-h3>

=== Hipótesis

Este escenario contrasta H3: el reparto según el valor de Shapley pertenece al núcleo con más frecuencia que el igualitario y reduce el número de unidades con incentivo para desviarse.

=== Variables

- *Criterio de reparto* (variable que se compara): igualitario, proporcional y Shapley exacto.
- *Heterogeneidad*: unidades polivalentes y especializadas.
- *Valores fijos*: 8 unidades, 15 focos, estrategia exhaustiva y ninguna avería. Se usa la estrategia exhaustiva porque un reparto solo puede estar en el núcleo si la estructura de coaliciones es óptima. Así, la inestabilidad no se debe a haber formado coaliciones peores.
- *Repeticiones*: 30 semillas por configuración, 180 ejecuciones en total.

El criterio de reparto no influye en qué coaliciones se forman. Por eso, con la misma semilla, los tres criterios se aplican exactamente a las mismas coaliciones y se pueden comparar por pares. El Anexo C repite el experimento con 15 unidades y la estrategia voraz, y mide aparte el error del valor de Shapley aproximado.

=== Métricas

Se usan las definidas en el Capítulo II: rondas cuyo reparto está en el núcleo, rondas en las que existe algún reparto estable, unidades con incentivo para desviarse, incentivo máximo, estabilidad interna e índice de Gini. Solo cuentan las rondas con algún foco resuelto, porque en las demás no hay nada que repartir.

La estabilidad interna no formaba parte del diseño inicial. Se añadió después de ver que las primeras mediciones no apoyaban H3, para averiguar la causa. Sirve, por tanto, para explicar el resultado, no para contrastar la hipótesis.
