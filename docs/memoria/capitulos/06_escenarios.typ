#import "../plantilla.typ": *

= Escenarios experimentales <cap-escenarios>

Este capítulo define los experimentos con los que se evalúa el sistema. Los comandos para repetirlos están en el Anexo C.

== Configuración

=== Hardware

Todas las medidas de tiempo se han tomado en un mismo portátil, con procesador Intel Core i5-10310U (4 núcleos y 8 hilos) y 15 GiB de memoria disponible para el sistema, conectado a la corriente y con el perfil de energía equilibrado. Los tiempos absolutos dependen de este equipo, por lo que solo interesan las diferencias entre estrategias. El resto de métricas no depende de la máquina, porque todo el azar procede de la semilla y el tiempo de cómputo no consume tiempo de simulación.

=== Software y versiones

Omarchy (Arch Linux) con núcleo Linux 7.3.11, OpenJDK 21.0.13.1, Gradle 9.7.1 (_wrapper_) y JaCaMo 1.3.1, que incluye Jason 3.3.2, CArtAgO 3.1, Moise 1.1 y NPL 0.6.1.

=== Variables <sec-variables>

Los escenarios varían el número de unidades y de focos, la estrategia, el criterio de reparto y tres condiciones. Los datos se generan con los rangos de la @tab-generacion, de forma que las ejecuciones con la misma semilla se puedan comparar por pares:

- *Número de focos:* es el total de la simulación. El número de rondas, en cambio, es un resultado, porque depende de cuándo se liberan las unidades.
- *Heterogeneidad:* las unidades son polivalentes (varios roles posibles) o especializadas (uno solo). Las especializadas son las mismas que las polivalentes, con igual posición, velocidad y especialidad principal, pero con capacidad 0 en el resto.
- *Holgura:* factor, 1 por defecto, que multiplica el margen entre la aparición de cada foco y su plazo. El resultado se redondea a un entero de al menos 1. Solo cambian los plazos.
- *Tasa de fallo:* probabilidad de que una unidad se averíe en cada viaje. El primer viaje de una unidad tiene la misma suerte con todas las estrategias, y quien se avería con una tasa también lo hace con cualquiera mayor. Ninguna estrategia añade miembros de reserva, así que se mide la capacidad de formar otra coalición con las unidades y el plazo que quedan.

=== Métricas <sec-metricas>

Las métricas de estabilidad, la equidad y el error del valor de Shapley aproximado se definen en la @sec-estabilidad. De las demás, cinco necesitan una definición precisa:

- *Ratio respecto al óptimo.* Es el valor de los focos asignados en una ronda dividido entre el máximo que se podía asignar con sus unidades libres y sus focos pendientes. Cuentan los focos asignados aunque después se averíe una unidad, porque se evalúa la decisión y no la suerte posterior. Se excluyen las rondas en las que ningún foco era atendible. El máximo se obtiene con una búsqueda exacta con poda que no es una de las estrategias comparadas; si supera un número fijo de estados, la ronda queda sin óptimo y se cuenta aparte.
- *Tiempo hasta la primera solución.* Es el tiempo de búsqueda, sin la enumeración de coaliciones, hasta que la estrategia dispone de una solución completa que podría devolver si se interrumpiera. No dice nada de su calidad. En la voraz, la aleatoria e IDP, que no tienen ninguna antes, coincide con el tiempo total.
- *Memoria.* Son los bytes que reserva el hilo que ejecuta la búsqueda, también sin la enumeración. Incluye lo que se libera antes de terminar, por lo que es una cota superior de la memoria ocupada a la vez. A cambio, no depende del recolector de basura de Java ni de los demás agentes. De cada ejecución se guarda la búsqueda que más reserva. En Contract Net es la de un solo iniciador.
- *Tamaño de los mensajes.* Son los bytes del contenido, sin la performativa, el emisor ni el receptor.
- *Perfil _anytime_.* Es la calidad de la mejor solución encontrada, respecto al óptimo de la ronda, según el porcentaje de tiempo de búsqueda transcurrido. H2 se mide en cada ronda, con el porcentaje de tiempo que se tarda en alcanzar el 90 % del óptimo. El tiempo de búsqueda incluye la preparación de los datos propia de cada estrategia. No cuentan las rondas en las que ningún foco era atendible.

=== Análisis estadístico <sec-analisis-estadistico>

Cada configuración se ejecuta con al menos 20 semillas. De cada métrica se dan la media y su intervalo de confianza al 95 %, calculado con la distribución t de Student.

Las opciones que se comparan usan las mismas semillas y, por tanto, se enfrentan a los mismos escenarios. Por eso se comparan por pares con la prueba de Wilcoxon de rangos con signo, que no supone que las diferencias sigan una distribución normal. Como en cada configuración se comparan varios pares, los valores p de una misma métrica se corrigen con el método de Holm, y una diferencia se considera significativa si el valor corregido es menor que 0,05. El tamaño del efecto es la correlación biserial por rangos, que va de -1 a 1: es 0 si las diferencias a favor de ambas opciones se compensan, y 1 si la primera obtiene un valor mayor en todas las semillas en las que no empatan.

Todos estos cálculos y las figuras se obtienen de los CSV con `experimentos/analizar.py` (Anexo D).

== Escenario 1: comparación de estrategias <sec-escenario-estrategias>

=== Hipótesis

Este escenario compara la calidad y el coste de las estrategias, y es el que contrasta H1 y H2. También comprueba tres expectativas del diseño (@tab-tecnicas): que la exhaustiva deja de ser viable al crecer la instancia, que la voraz se acerca al óptimo con un coste mucho menor y que Contract Net prescinde del centro a cambio de más mensajes.

H1 se contrasta con los tiempos y la memoria de IDP frente a los de la exhaustiva; con 25 unidades, solo en las semillas que ambas terminan. H2, con el instante en que IP alcanza el 90 % del óptimo.

IDP e IP tienen tres versiones (@tab-versiones). Las dos hipótesis se contrastan con la adaptada, la única viable con los tres tamaños, y se dan también los resultados de la original, con los focos como jugadores. Esta elección se hizo después de ver los resultados de una prueba piloto, por lo que el Capítulo VII indica si la conclusión cambiaría con la original.

=== Variables

- *Estrategia* (variable que se compara): exhaustiva, voraz, Contract Net, aleatoria y las tres versiones de IDP e IP. IP adaptado se ejecuta con todos los tamaños. Las demás versiones de IDP e IP, solo con 15 focos y, con 25 unidades, solo la original y la adaptada.
- *Número de unidades*: 8, 15 y 25. La exhaustiva se ejecuta con 8 y con 15. Con 25 su tiempo se dispara en muchas rondas, por lo que se ejecuta solo con 15 focos. Con 15 y con 25 tiene un límite de 120 segundos por ejecución, incluido el arranque, para medir en cuántas termina. Las versiones de IDP e IP tienen ese mismo límite con todos los tamaños.
- *Número de focos*: 5, 15 y 30.
- *Valores fijos*: unidades polivalentes, reparto igualitario, holgura 1 y ninguna avería.
- *Repeticiones*: semillas de la 1 a la 20.

Los tiempos y la memoria se miden aparte, con 15 focos y una sola ejecución a la vez, para que las ejecuciones no compitan por el procesador: con 8 unidades y las cuatro estrategias, y con 25 unidades. La exhaustiva con 15 unidades y las versiones de IDP e IP también se ejecutan así. Se resumen con la mediana y el máximo, porque unas pocas ejecuciones concentran la mayor parte y la media no representa a ninguna.

Las ejecuciones que superan el límite no tienen métricas. Como suelen ser las de los escenarios más difíciles, la media de las que terminan no es comparable con la de las demás estrategias. Por eso se indica cuántas han terminado, y las comparaciones usan solo las semillas completadas por ambas.

=== Métricas

Porcentaje del valor total que se consigue, porcentaje de focos resueltos en plazo y las cinco métricas de la @sec-metricas, además del tiempo de enumeración y de búsqueda y del número de mensajes.

== Escenario 2: condiciones adversas <sec-escenario-adversas>

=== Hipótesis

Este escenario no contrasta ninguna de las tres hipótesis, sino que comprueba si las diferencias entre estrategias se mantienen cuando empeoran las condiciones. Se espera que los plazos más ajustados, las averías y las unidades especializadas reduzcan el valor obtenido con cualquier estrategia.

=== Variables

Se parte de una configuración base de 8 unidades polivalentes, 15 focos, holgura 1 y ninguna avería, y se cambia un solo factor cada vez:

- *Holgura de los plazos*: 0,5 y 2.
- *Probabilidad de avería en cada viaje*: 0,1 y 0,3.
- *Heterogeneidad*: unidades especializadas.

Se comparan la exhaustiva, la voraz, Contract Net y la aleatoria con las mismas 20 semillas. IDP e IP no se incluyen, porque sus versiones óptimas alcanzan en cada ronda el mismo valor que la exhaustiva.

=== Métricas

Porcentaje del valor conseguido, porcentaje de focos resueltos en plazo y obligaciones incumplidas.

== Escenario 3: estabilidad del reparto <sec-escenario-h3>

=== Hipótesis

Este escenario contrasta H3, es decir, si el valor de Shapley es más estable que el reparto igualitario.

=== Variables

- *Criterio de reparto* (variable que se compara): igualitario, proporcional y Shapley exacto.
- *Heterogeneidad*: unidades polivalentes y especializadas.
- *Valores fijos*: 8 unidades, 15 focos, estrategia exhaustiva y ninguna avería. Se usa la estrategia exhaustiva porque un reparto solo puede estar en el núcleo si la estructura de coaliciones es óptima. Así, la inestabilidad no se debe a haber formado coaliciones peores. Tampoco hay averías, porque los miembros de una coalición que falla no cobran y eso provocaría una inestabilidad ajena al criterio.
- *Repeticiones*: 30 semillas por configuración, 180 ejecuciones en total.

El criterio de reparto no influye en qué coaliciones se forman, así que, con la misma semilla, los tres se aplican a las mismas. El Anexo C repite el experimento con 15 unidades y la estrategia voraz, y mide aparte el error del valor de Shapley aproximado.

=== Métricas

Se usan las cinco de la @sec-estabilidad y el índice de Gini. Solo cuentan las rondas con algún foco resuelto, porque en las demás no hay nada que repartir. La pertenencia al núcleo se da también respecto a las rondas en las que existe algún reparto estable, porque en las demás ningún criterio puede lograrla.

La estabilidad interna se añadió después de ver que las primeras mediciones no apoyaban H3. Sirve para explicar el resultado, no para contrastar la hipótesis.
