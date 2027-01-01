#import "../plantilla.typ": *

= Resultados <cap-resultados>

== Resultados obtenidos

Los corchetes indican el intervalo de confianza al 95 %. Los valores p están corregidos con el método de Holm (@sec-analisis-estadistico).

=== Comparación de estrategias <sec-resultados-estrategias>

De las versiones de IDP e IP, este apartado solo incluye IP adaptado, la única que alcanza el óptimo de la ronda y termina todas las ejecuciones con los tres tamaños. Sirve de referencia óptima con 25 unidades, donde la exhaustiva no es viable. Las demás se comparan en la @sec-resultados-idp-ip: las originales e IDP adaptado no terminan todas las ejecuciones con 25 unidades, y las versiones foco a foco obtienen lo mismo que la voraz. Las pruebas estadísticas se hacen entre las otras cuatro estrategias, porque el ratio de IP adaptado es siempre 1, igual que el de la exhaustiva.

#figure(
  image("../figuras/resultados_valor.svg", width: 100%),
  caption: [Porcentaje del valor de los focos que consigue cada estrategia: media de 20 semillas e intervalo de confianza al 95 %.],
) <fig-valor>

#figure(
  image("../figuras/resultados_ratio.svg", width: 100%),
  caption: [Ratio medio respecto al óptimo de cada ronda.],
) <fig-ratio>

*Calidad.* La @fig-valor muestra el valor conseguido y la @fig-ratio, la calidad de cada ronda. La voraz y Contract Net obtienen de media entre el 97 % y el 100 % del óptimo de la ronda. La diferencia con la exhaustiva es significativa con 8 unidades y 30 focos ($p$~=~0,012) y con 15 unidades y 15 o 30 focos ($p$~=~0,047 y $p$~<~0,001). En el valor total, en cambio, ninguna diferencia entre las tres es significativa ($p$~≥~0,22).

IP adaptado alcanza el óptimo de todas las rondas en las 180 ejecuciones. Con 8 y con 15 unidades consigue un valor medio muy parecido al de la exhaustiva, a menos de un punto. Con 25 unidades, la voraz y Contract Net quedan a menos de medio punto de él: el 98,9 % del valor frente al 99,4 % con 30 focos.

La aleatoria es peor que la exhaustiva, la voraz y Contract Net con 15 y con 30 focos, sea cual sea el número de unidades ($p$~≤~0,017), con diferencias de entre 4 y 13 puntos del valor. Con 5 focos solo es significativa su diferencia con la exhaustiva con 15 unidades ($p$~=~0,006), y con 25 unidades todas las estrategias resuelven todos los focos.

#figure(
  image("../figuras/resultados_mensajes.svg", width: 100%),
  caption: [Mensajes enviados en cada ejecución.],
) <fig-mensajes>

*Comunicación.* Contract Net envía entre 3 y 5 veces más mensajes que la voraz (@fig-mensajes), con $p$~<~0,001 en todas las configuraciones. Además, cada mensaje ocupa aproximadamente el doble: entre 33 y 35 bytes, frente a entre 15 y 18.

*Tiempo y memoria.* La @tab-tiempos recoge el coste de la búsqueda. Con 8 unidades es despreciable en todas las estrategias. Con 15, la exhaustiva termina las 60 ejecuciones, y la peor suma 2,5 segundos de búsqueda. Con 25 termina 12 de 20 en el límite de 120 segundos, y en esas 12 la búsqueda suma entre 0,6 y 103 segundos. La voraz no llega a 0,1 segundos en ninguna de las 20.

#figure(
  table(
    columns: (1fr, 1.2fr, 1.4fr, 1.4fr, 1.4fr),
    align: (center, left, center, center, center),
    table.header[Unidades][Estrategia][Búsqueda, mediana (ms)][Búsqueda, máximo (ms)][Memoria, mediana (KiB)],
    table.cell(rowspan: 4)[8], [Exhaustiva], [0,018], [1,35], [16],
    [Voraz], [0,012], [0,11], [13],
    [Contract Net], [0,017], [0,08], [10],
    [Aleatoria], [0,009], [0,04], [14],
    [15], [Exhaustiva], [1,9], [171], [353],
    table.cell(rowspan: 4)[25], [Exhaustiva (12 de 20)], [5207], [10328], [4868],
    [Voraz], [1,4], [9,5], [8874],
    [Contract Net], [1,6], [14,9], [6600],
    [Aleatoria], [0,3], [1,4], [2308],
  ),
  caption: [Tiempo de búsqueda por ronda y memoria de la mayor búsqueda, con 15 focos y una sola ejecución a la vez. El tiempo es la media de las rondas de cada ejecución. En la exhaustiva con 25 unidades solo cuentan las ejecuciones que terminan, que son las más fáciles.],
) <tab-tiempos>

=== IDP e IP (H1 y H2) <sec-resultados-idp-ip>

*Calidad.* Las versiones original y adaptada alcanzan el óptimo en todas las rondas de las ejecuciones que terminan. Las versiones foco a foco obtienen exactamente los mismos resultados que la voraz en las 40 ejecuciones de cada una.

El valor total no coincide siempre entre las estrategias exactas, aunque todas sean óptimas en cada ronda, porque eligen soluciones empatadas distintas. Con 15 unidades, la exhaustiva e IDP adaptado difieren en 5 de las 20 semillas. Ninguna de esas diferencias es significativa ($p$~=~1), y para comparar la calidad se usa el ratio por ronda.

#figure(
  table(
    columns: (0.75fr, 1.55fr, 0.85fr, 1.2fr, 1.2fr, 1.2fr),
    align: (center, left, center, center, center, center),
    table.header[Unidades][Estrategia][Terminan][Búsqueda, mediana (ms)][Búsqueda, máximo (ms)][Memoria, mediana (KiB)],
    table.cell(rowspan: 7)[8], [Exhaustiva], [20 de 20], [0,018], [1,35], [16],
    [IDP original], [20 de 20], [0,020], [0,22], [57],
    [IDP foco a foco], [20 de 20], [0,027], [0,28], [28],
    [IDP adaptado], [20 de 20], [0,013], [0,09], [27],
    [IP original], [20 de 20], [0,090], [2,21], [66],
    [IP foco a foco], [20 de 20], [0,020], [0,20], [27],
    [IP adaptado], [20 de 20], [0,017], [0,09], [27],
    table.cell(rowspan: 7)[15], [Exhaustiva], [20 de 20], [1,9], [171], [353],
    [IDP original], [20 de 20], [6,2], [30], [2378],
    [IDP foco a foco], [20 de 20], [0,94], [6,8], [841],
    [IDP adaptado], [20 de 20], [0,65], [4,4], [661],
    [IP original], [16 de 20], [1187], [8960], [1645],
    [IP foco a foco], [20 de 20], [0,54], [2,9], [768],
    [IP adaptado], [20 de 20], [0,23], [2,9], [518],
    table.cell(rowspan: 5)[25], [Exhaustiva], [12 de 20], [5207], [10328], [4868],
    [IDP original], [0 de 20], [—], [—], [—],
    [IDP adaptado], [15 de 20], [2108], [11254], [137~355],
    [IP original], [0 de 20], [—], [—], [—],
    [IP adaptado], [20 de 20], [9,1], [45], [20~800],
  ),
  caption: [Tiempo de búsqueda por ronda y memoria de la mayor búsqueda de IDP e IP, medidos como en la @tab-tiempos. Donde no terminan todas, los valores solo incluyen las que lo hacen, que suelen ser las más fáciles.],
) <tab-tiempos-idp-ip>

*Tiempo.* La @tab-tiempos-idp-ip compara las versiones con la exhaustiva:

- *IDP adaptado* es más rápido que la exhaustiva con 15 unidades ($p$~<~0,001), con una mejora mediana de 3,2 veces. La diferencia no es significativa ni con 8 ($p$~=~0,39) ni con 25 en las 12 semillas que ambas terminan ($p$~=~0,47).
- *IP adaptado* es más rápido con 15 unidades (7,9 veces de mediana, $p$~<~0,001) y con 25 (733 veces, $p$~=~0,003). Es la única versión que termina todas las ejecuciones con 25 unidades.
- *Las versiones originales* no mejoran a la exhaustiva. IDP no se distingue de ella con 8 ni con 15 unidades ($p$~≥~0,74), e IP es más lento con 15 ($p$~=~0,002). Con 25 no termina ninguna de las 40 ejecuciones: 26 superan los 120 segundos y 14, el máximo de 26 jugadores.

*Memoria.* La exhaustiva reserva menos que las versiones óptimas de IDP e IP con cualquier tamaño ($p$~<~0,01 en todos los casos). Con 25 unidades, IDP adaptado necesita una mediana de 134 MiB y un máximo de 513. Aun así, las 5 ejecuciones que no termina se deben al límite de tiempo y ninguna al tamaño de la tabla.

*Perfil _anytime_.* IP adaptado no alcanza el 90 % del óptimo en menos del 5 % del tiempo en ninguna ronda (@fig-perfil). De media tarda el 87,6 % [85,4; 89,8] del tiempo de la ronda con 8 unidades, el 93,1 % [91,2; 95,1] con 15 y el 99,0 % [98,6; 99,3] con 25. IP original tarda el 74 % con 8 y con 15, y solo cumple la condición en el 2,2 % de las rondas con 15 unidades.

#figure(
  image("../figuras/resultados_perfil.svg", width: 100%),
  caption: [Calidad media de la mejor solución de IP según el tiempo de búsqueda transcurrido, en escala logarítmica. Las líneas de puntos marcan el 90 % del óptimo y el 5 % del tiempo.],
) <fig-perfil>

=== Condiciones adversas <sec-resultados-adversas>

#figure(
  table(
    columns: (1.45fr, 1.2fr, 1.2fr, 1.2fr, 1.2fr),
    align: (left, center, center, center, center),
    table.header[Condición][Exhaustiva][Voraz][Contract Net][Aleatoria],
    [Base], [66,3 [59,9; 72,8]], [65,3 [59,0; 71,6]], [65,5 [59,0; 72,1]], [57,3 [51,6; 62,9]],
    [Holgura 0,5], [49,6 [41,7; 57,5]], [46,5 [39,2; 53,8]], [46,8 [39,3; 54,2]], [39,5 [33,5; 45,5]],
    [Holgura 2], [83,0 [78,5; 87,5]], [78,6 [74,2; 82,9]], [78,6 [74,2; 82,9]], [63,2 [57,4; 69,0]],
    [Averías 0,1], [45,3 [38,2; 52,5]], [44,5 [37,5; 51,4]], [44,5 [37,5; 51,4]], [40,6 [33,0; 48,1]],
    [Averías 0,3], [28,4 [22,0; 34,7]], [27,9 [20,6; 35,2]], [27,9 [20,6; 35,2]], [22,8 [16,2; 29,4]],
    [Especializadas], [27,1 [20,0; 34,3]], [24,9 [18,6; 31,1]], [24,9 [18,6; 31,1]], [24,7 [17,9; 31,4]],
  ),
  caption: [Porcentaje del valor conseguido en condiciones adversas (8 unidades, 15 focos, 20 semillas).],
) <tab-adversas>

Los plazos a la mitad, las averías y las unidades especializadas reducen el valor con todas las estrategias ($p$~<~0,001 frente a la base; @tab-adversas). El factor que más lo reduce es la especialización, junto con las averías de probabilidad 0,3. Duplicar la holgura lo aumenta con todas ($p$~<~0,001) menos con la aleatoria ($p$~=~0,067).

Las diferencias entre estrategias cambian con las condiciones:

- *Con plazos al doble* se amplían. Es el único caso en el que la exhaustiva consigue significativamente más valor que la voraz: 4,4 puntos ($p$~=~0,010).
- *Con plazos a la mitad* solo es significativa la ventaja de la exhaustiva sobre la aleatoria ($p$~=~0,012).
- *Con averías o con unidades especializadas* ninguna diferencia es significativa.

Solo hay obligaciones incumplidas cuando hay averías: de media, entre 2,0 y 2,1 por ejecución con probabilidad 0,1 y entre 4,2 y 4,5 con 0,3.

=== Estabilidad del reparto (H3) <sec-resultados-h3>

#block(sticky: true)[La @tab-h3-nucleo muestra los resultados del escenario de la @sec-escenario-h3, sumando las 30 semillas. Las unidades con incentivo son la media por ronda, y el incentivo máximo, la media de los máximos de cada ejecución con algún reparto.]

#figure(
  table(
    columns: (1.25fr, 1.15fr, 1.25fr, 1.05fr, 1.05fr),
    align: (left, center, center, center, center),
    table.header[Criterio][Rondas en el núcleo][Respecto a las que admiten un reparto estable][Unidades con incentivo][Incentivo máximo],
    table.cell(colspan: 5)[_Polivalentes: 218 rondas; en 126 (57,8 %) existe algún reparto estable_],
    [Igualitario], [75 (34,4 %)], [59,5 %], [3,28], [5,57],
    [Proporcional], [74 (33,9 %)], [58,7 %], [3,31], [5,74],
    [Shapley], [77 (35,3 %)], [61,1 %], [3,25], [5,54],
    table.cell(colspan: 5)[_Especializadas: 109 rondas; en 104 (95,4 %) existe algún reparto estable_],
    [Igualitario], [29 (26,6 %)], [27,9 %], [2,78], [4,14],
    [Proporcional], [29 (26,6 %)], [27,9 %], [2,78], [4,14],
    [Shapley], [29 (26,6 %)], [27,9 %], [2,78], [4,14],
  ),
  caption: [Pertenencia al núcleo e incentivo para desviarse según el criterio de reparto (8 unidades, 15 focos, estrategia exhaustiva).],
) <tab-h3-nucleo>

La @tab-h3-pruebas compara Shapley con el igualitario por pares de la misma semilla. Con unidades especializadas, los dos criterios coinciden en estas cuatro métricas en todas las semillas.

#figure(
  table(
    columns: (1.6fr, 1.3fr, 1.3fr, 0.95fr, 0.65fr, 0.65fr),
    align: (left, center, center, center, center, center),
    table.header[Métrica por ejecución][Igualitario][Shapley][Semillas distintas][p][Efecto],
    [Rondas en el núcleo (%)], [34,0 [26,4; 41,6]], [34,9 [27,3; 42,6]], [2 de 30], [1,00], [1,00],
    [Respecto a las que admiten un reparto estable (%)], [58,2 [47,5; 68,9]], [59,7 [49,2; 70,2]], [2 de 30], [1,00], [1,00],
    [Unidades con incentivo por ronda], [3,29 [2,88; 3,69]], [3,26 [2,85; 3,67]], [6 de 30], [0,44], [−0,43],
    [Repartos estables dentro de la coalición (%)], [95,3 [92,9; 97,8]], [97,6 [95,7; 99,5]], [5 de 30], [0,13], [1,00],
  ),
  caption: [Comparación estadística de Shapley con el igualitario con unidades polivalentes. Las medias son por ejecución, por lo que difieren de los totales de la @tab-h3-nucleo. El efecto es positivo si Shapley obtiene un valor mayor.],
) <tab-h3-pruebas>

La @tab-h3-interna recoge las medidas que se calculan en cada coalición por separado. La última columna indica cuántos repartos son idénticos al igualitario, y se ha obtenido comparando los pagos que muestra la traza de cada ejecución.

#figure(
  table(
    columns: (1.25fr, 1.35fr, 0.9fr, 1.3fr),
    align: (left, center, center, center),
    table.header[Criterio][Estables dentro de la coalición][Gini medio][Iguales al igualitario],
    table.cell(colspan: 4)[_Polivalentes: 288 repartos_],
    [Igualitario], [274 (95,1 %)], [0], [—],
    [Proporcional], [272 (94,4 %)], [0,036], [234 (81,3 %)],
    [Shapley], [280 (97,2 %)], [0,015], [261 (90,6 %)],
    table.cell(colspan: 4)[_Especializadas: 122 repartos_],
    [Igualitario], [122 (100 %)], [0], [—],
    [Proporcional], [122 (100 %)], [0], [122 (100 %)],
    [Shapley], [122 (100 %)], [0,005], [118 (96,7 %)],
  ),
  caption: [Estabilidad interna y equidad según el criterio de reparto. El índice de Gini excluye un reparto de Shapley con algún pago negativo, con unidades polivalentes.],
) <tab-h3-interna>

== Análisis

=== Por qué la voraz queda tan cerca del óptimo

La voraz solo pierde valor cuando atender primero el foco más valioso ocupa unidades que habrían resuelto otros focos de más valor en conjunto. Esos conflictos son poco frecuentes: en 128 de las 180 ejecuciones alcanza el óptimo en todas las rondas. Cuando ocurren, la pérdida no siempre se traslada al total, porque el óptimo de una ronda no tiene en cuenta los focos que aparecerán después. Por eso, con 8 unidades y 5 focos, la exhaustiva consigue incluso algo menos de valor que la voraz (76,9 % frente a 78,2 %), aunque la diferencia no es significativa.

Contract Net obtiene exactamente el mismo valor que la voraz en 177 de las 180 ejecuciones. Es coherente con su diseño, porque cada iniciador elige con el mismo criterio que la voraz.

=== Por qué importa más la representación que el algoritmo

El mismo IP pasa de ser más lento que la fuerza bruta a resolver 25 unidades en milisegundos, solo por cómo se representa $v(C, t)$. Con los focos como jugadores hay dos dificultades:

- *Casi todas las coaliciones valen 0.* Solo tienen valor las uniones de un foco con una de sus coaliciones minimales, pero IDP recorre los subconjuntos de todos los jugadores igualmente, e IP tiene que repartir en coaliciones sin valor a los jugadores que sobran.
- *La cota de IP es poco informativa.* Depende solo del tamaño de cada coalición, así que una estructura con varias del mismo tamaño cuenta varias veces el valor del mejor foco.

IP adaptado evita las dos: solo considera coaliciones minimales y su cota cuenta cada foco una vez. Hay que añadir que nuestra implementación de IP original recorre también subconjuntos de un tamaño que no corresponde, por lo que sus tiempos son mayores de lo necesario.

La exhaustiva parte con ventaja frente a las versiones originales porque también trabaja solo con coaliciones minimales. A cambio no usa cotas, de modo que la mejora de 733 veces de IP adaptado mide la distancia con una referencia sin optimizar, no con el mejor método posible.

=== Por qué IP adaptado no se comporta como un algoritmo _anytime_

Casi todo su tiempo es preparación: representar las coaliciones minimales, agruparlas por tamaño y ordenarlas. La primera solución no aparece hasta el 87 %, el 95 % y el 99 % del tiempo de la ronda (medianas con 8, 15 y 25 unidades), y a partir de ahí la búsqueda termina enseguida.

=== Qué limita el resultado en condiciones adversas

La elección de la estrategia importa cuando hay alternativas entre las que elegir. Con plazos holgados llegan a tiempo más coaliciones, y el ratio de la aleatoria respecto al óptimo baja de 0,88 a 0,77: hay más formas de elegir mal.

Con unidades especializadas ocurre lo contrario. La voraz alcanza el óptimo en todas las rondas y consigue el mismo valor que la exhaustiva en 18 de las 20 semillas, y el mismo que la aleatoria en 14. Lo que limita el resultado son las unidades disponibles, no el algoritmo.

Con averías, en cambio, las decisiones sí son distintas: el ratio de la aleatoria sigue en torno a 0,87, frente al 0,99 de la voraz. Pero parte de las coaliciones se disuelve antes de llegar, de modo que el valor final depende menos de haber elegido bien. La diferencia que queda no es significativa.

=== Por qué el valor de Shapley apenas mejora la estabilidad

Los tres criterios obtienen casi los mismos resultados, por tres causas.

*Shapley suele coincidir con el igualitario.* Ocurre en el 90,6 % de los repartos con unidades polivalentes y en el 96,7 % con especializadas. Las coaliciones son minimales, así que casi nunca hay un subgrupo que pueda resolver un foco por su cuenta. Sin esas alternativas, todos los miembros son igual de imprescindibles y el valor de Shapley les da lo mismo.

*La inestabilidad viene de fuera de la coalición.* Con unidades especializadas, los 122 repartos de Shapley son estables dentro de su coalición. Sin embargo, 80 de las 109 rondas quedan fuera del núcleo. En ellas, por tanto, quien bloquea el reparto no es un subgrupo de la coalición, sino un grupo con alguna unidad ajena, libre o de otra coalición, o bien la coalición entera, si le conviene otro foco. Tampoco se debe a que el núcleo esté vacío, porque en 75 de esas 80 rondas existía un reparto estable.

#ejemplo[
  *Ejemplo.* Un incendio de valor 6 necesita un sanitario y un bombero, y a tiempo solo pueden llegar un bombero $b$ y dos sanitarios iguales, $s_1$ y $s_2$. Se forma ${s_1, b}$. Ninguno de los dos puede resolver el foco solo, así que Shapley da 3 a cada uno, igual que el criterio igualitario. Pero ${s_2, b}$ también puede resolverlo y recibe $0 + 3 < 6$, por lo que bloquea el reparto. El único reparto estable es $x_b = 6$, $x_(s_1) = x_(s_2) = 0$: como los sanitarios son intercambiables, compiten entre ellos y todo el valor es para la unidad escasa.
]

El núcleo premia la escasez de una unidad en toda la zona, mientras que el juego interno solo mide lo imprescindible que es dentro de su coalición.

*A veces no existe ningún reparto estable.* Con unidades polivalentes sucede en 92 de las 218 rondas (42,2 %). Con especializadas solo ocurre en 5 de 109. Una unidad polivalente puede formar parte de más coaliciones alternativas, de modo que hay más grupos que satisfacer a la vez con el mismo valor.

Donde más se nota la ventaja de Shapley es dentro de la coalición. Con unidades polivalentes, la proporción de repartos internamente estables sube del 95,1 % al 97,2 %. En las 30 semillas, nunca obtiene menos repartos de este tipo que el igualitario, y obtiene más en 5. La diferencia no llega a ser significativa con 8 unidades ($p$~=~0,13), pero sí con 15 unidades especializadas ($p$~=~0,047, Anexo C).

== Comparación con la teoría

=== Contraste de H1

*H1 no se confirma.*

- *Tiempo:* IDP adaptado es más rápido que la exhaustiva con 15 unidades, pero unas 3 veces y no varios órdenes de magnitud. IDP original no la mejora con ningún tamaño.
- *Memoria:* IDP necesita mucha más que la exhaustiva, como predice la teoría, pero no se puede afirmar que lo limite antes que el tiempo. A IDP adaptado lo detiene el tiempo en las 5 ejecuciones que no termina. Con las versiones originales y 25 unidades ocurren ambas cosas: 26 ejecuciones superan el límite de tiempo y 14, el de jugadores, que acota la memoria de la tabla.

La ventaja teórica de IDP se da frente a la enumeración de todas las particiones, cuyo número crece según la @eq-bell. Aquí, la Propiedad 1 reduce también el trabajo de la exhaustiva, que solo combina coaliciones minimales. Además, IDP adaptado no es el algoritmo de Rahwan y Jennings, sino otra programación dinámica, por lo que su resultado no se puede extender a IDP en general.

=== Contraste de H2

*H2 no se confirma* con ninguna de las dos versiones: ambas necesitan de media más del 70 % del tiempo para alcanzar el 90 % del óptimo. IP adaptado sí es preferible en un dominio con plazos, pero por un motivo distinto del que supone la hipótesis: obtiene el óptimo en milisegundos, no una buena solución mucho antes de terminar.

La hipótesis supone una búsqueda larga que mejora poco a poco, y aquí casi nunca la hay:

- *En IP adaptado, casi todo el tiempo es preparación*, como se ha visto en el análisis. En parte se debe a nuestra implementación, que procesa todas las coaliciones minimales antes de dar una solución.
- *La calidad avanza a saltos.* La primera solución de IP adaptado atiende un solo foco, y hay pocos en cada ronda. Si lo óptimo es atender uno de valor 10 y otro de valor 5, se pasa del 67 % al 100 % sin nada intermedio, por lo que alcanzar el 90 % suele exigir encontrar casi el óptimo. Esa primera solución solo llega al 90 % en el 59 %, el 49 % y el 35 % de las rondas con 8, 15 y 25 unidades.
- *En IP original, la cota orienta mal la búsqueda.* En el 10 % de rondas más largas con 15 unidades, la primera solución aparece al 0,1 % del tiempo, pero el 90 % del óptimo no se alcanza hasta el 34 % (medianas). Aunque la búsqueda es larga, tampoco se cumple H2.

Además, H2 mide el tiempo en relación con el total del propio algoritmo, así que penaliza a los que terminan pronto. El resultado se refiere a estas implementaciones y a estos escenarios, no a los algoritmos _anytime_ en general. Con más focos por ronda y una búsqueda que pesara más que la preparación, podría ser distinto.

=== Contraste de H3

*H3 no se confirma.* Con unidades polivalentes, las diferencias van en el sentido previsto, pero son muy pequeñas y no son significativas (@tab-h3-pruebas):

- *Pertenencia al núcleo:* Shapley solo supera al igualitario en 2 de las 30 semillas con unidades polivalentes, y en ninguna con especializadas.
- *Unidades con incentivo para desviarse:* el total baja de 715 a 708 con polivalentes (un 1,0 %) y no cambia con especializadas (303).

Con tan pocas semillas en las que los criterios difieren, la prueba de Wilcoxon apenas puede detectar una diferencia. El resultado no demuestra, por tanto, que los criterios sean equivalentes, sino que en este dominio casi siempre dan la misma estabilidad.

Tampoco contradice la teoría: la garantía de que el valor de Shapley pertenece al núcleo exige un juego convexo, y este no lo es. H3 supone que la inestabilidad nace dentro de la coalición, y en este dominio procede sobre todo de la competencia externa.

=== Comportamientos emergentes

Contract Net muestra un comportamiento emergente, aunque limitado. Cada iniciador elige la coalición de su foco sin conocer lo que eligen los demás, y cada unidad decide qué oferta acepta. Aun así, el valor total coincide con el de la voraz centralizada en 177 de las 180 ejecuciones. En parte es por diseño, porque el criterio de elección es el mismo, pero muestra que se puede descentralizar casi sin cambiar el resultado.
