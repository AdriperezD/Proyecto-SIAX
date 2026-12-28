#import "../plantilla.typ": *

= Resultados <cap-resultados>

== Resultados obtenidos

Los corchetes indican el intervalo de confianza al 95 %. Los valores p están corregidos con el método de Holm (@sec-analisis-estadistico).

=== Comparación de estrategias <sec-resultados-estrategias>

#figure(
  image("../figuras/resultados_valor.svg", width: 100%),
  caption: [Porcentaje del valor de los focos que consigue cada estrategia: media de 20 semillas e intervalo de confianza al 95 %.],
) <fig-valor>

#figure(
  image("../figuras/resultados_ratio.svg", width: 100%),
  caption: [Ratio medio respecto al óptimo de cada ronda.],
) <fig-ratio>

*Calidad.* La @fig-valor muestra el valor conseguido y la @fig-ratio, la calidad de cada ronda. La voraz y Contract Net obtienen de media entre el 97 % y el 100 % del óptimo de la ronda. La diferencia con la exhaustiva es significativa con 8 unidades y 30 focos ($p$~=~0,012) y con 15 unidades y 15 o 30 focos ($p$~=~0,047 y $p$~<~0,001). En el valor total, en cambio, ninguna diferencia entre las tres es significativa ($p$~≥~0,22).

La aleatoria es peor que todas las demás con 15 y con 30 focos, sea cual sea el número de unidades ($p$~≤~0,017), con diferencias de entre 4 y 13 puntos del valor. Con 5 focos solo es significativa su diferencia con la exhaustiva con 15 unidades ($p$~=~0,006), y con 25 unidades todas las estrategias resuelven todos los focos.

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

La @tab-h3-nucleo muestra los resultados del escenario de la @sec-escenario-h3, sumando las 30 semillas. Las unidades con incentivo son la media por ronda, y el incentivo máximo, la media de los máximos de cada ejecución.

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
    [Igualitario], [29 (26,6 %)], [27,9 %], [2,78], [4,00],
    [Proporcional], [29 (26,6 %)], [27,9 %], [2,78], [4,00],
    [Shapley], [29 (26,6 %)], [27,9 %], [2,78], [4,01],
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

Contract Net obtiene exactamente el mismo valor que la voraz en 177 de las 180 ejecuciones. Es coherente con su diseño, porque cada iniciador elige con el mismo criterio que la voraz. Prescindir del centro no cuesta valor en este dominio, pero sí mensajes.

=== Qué limita el resultado en condiciones adversas

La elección de la estrategia importa cuando hay alternativas entre las que elegir. Con plazos holgados llegan a tiempo más coaliciones, y el ratio de la aleatoria respecto al óptimo baja de 0,88 a 0,77: hay más formas de elegir mal.

Con unidades especializadas ocurre lo contrario. La voraz alcanza el óptimo en todas las rondas y consigue el mismo valor que la exhaustiva en 18 de las 20 semillas, y el mismo que la aleatoria en 14. Lo que limita el resultado son las unidades disponibles, no el algoritmo.

Con averías, en cambio, las decisiones sí son distintas: el ratio de la aleatoria sigue en torno a 0,87, frente al 0,99 de la voraz. Pero parte de las coaliciones se disuelve antes de llegar, de modo que el valor final depende menos de haber elegido bien. Con 20 semillas, la diferencia que queda no se distingue del azar.

=== Por qué el valor de Shapley apenas mejora la estabilidad

Los tres criterios obtienen casi los mismos resultados. Con unidades polivalentes, Shapley está en el núcleo en 77 rondas y el igualitario en 75; con especializadas, ambos en 29. Hay tres causas.

*Shapley suele coincidir con el igualitario.* Ocurre en el 90,6 % de los repartos con unidades polivalentes y en el 96,7 % con especializadas. Las coaliciones son minimales, así que casi nunca hay un subgrupo que pueda resolver un foco por su cuenta. Sin esas alternativas, todos los miembros son igual de imprescindibles y el valor de Shapley les da lo mismo.

*La inestabilidad viene de fuera de la coalición.* Con unidades especializadas, los 122 repartos de Shapley son estables dentro de su coalición. Sin embargo, 80 de las 109 rondas quedan fuera del núcleo. En ellas, por tanto, quien bloquea el reparto no es un subgrupo de la coalición, sino un grupo con alguna unidad ajena, libre o de otra coalición, o bien la coalición entera, si le conviene otro foco. Tampoco se debe a que el núcleo esté vacío, porque en 75 de esas 80 rondas existía un reparto estable.

#ejemplo[
  *Ejemplo.* Un incendio de valor 6 necesita un sanitario y un bombero, y a tiempo solo pueden llegar un bombero $b$ y dos sanitarios iguales, $s_1$ y $s_2$. Se forma ${s_1, b}$. Ninguno de los dos puede resolver el foco solo, así que Shapley da 3 a cada uno, igual que el criterio igualitario. Pero ${s_2, b}$ también puede resolverlo y recibe $0 + 3 < 6$, por lo que bloquea el reparto. El único reparto estable es $x_b = 6$, $x_(s_1) = x_(s_2) = 0$: como los sanitarios son intercambiables, compiten entre ellos y todo el valor es para la unidad escasa.
]

El núcleo premia la escasez de una unidad en toda la zona, mientras que el juego interno solo mide lo imprescindible que es dentro de su coalición. El valor de Shapley de ese juego no puede saber que $s_1$ es sustituible.

*A veces no existe ningún reparto estable.* Con unidades polivalentes sucede en 92 de las 218 rondas (42,2 %), y en ellas ningún criterio puede pertenecer al núcleo. Con especializadas solo ocurre en 5 de 109. Una unidad polivalente puede formar parte de más coaliciones alternativas, de modo que hay más grupos que satisfacer a la vez con el mismo valor.

Donde más se nota la ventaja de Shapley es dentro de la coalición. Con unidades polivalentes, la proporción de repartos internamente estables sube del 95,1 % al 97,2 %. En las 30 semillas, nunca obtiene menos repartos de este tipo que el igualitario, y obtiene más en 5. La diferencia no llega a ser significativa con 8 unidades ($p$~=~0,13), pero sí con 15 unidades especializadas ($p$~=~0,047, Anexo C).

== Comparación con la teoría

=== Contraste de H3

*H3 no se confirma.* Con unidades polivalentes, las diferencias van en el sentido previsto, pero son muy pequeñas y no son significativas (@tab-h3-pruebas):

- *Pertenencia al núcleo:* Shapley solo supera al igualitario en 2 de las 30 semillas con unidades polivalentes, y en ninguna con especializadas.
- *Unidades con incentivo para desviarse:* el total baja de 715 a 708 con polivalentes (un 1,0 %) y no cambia con especializadas (303).

Con tan pocas semillas en las que los criterios difieren, la prueba de Wilcoxon apenas puede detectar una diferencia. El resultado no demuestra, por tanto, que los criterios sean equivalentes, sino que en este dominio casi siempre dan la misma estabilidad.

El resultado no contradice la teoría. La condición habitual para garantizar que el valor de Shapley pertenece al núcleo es que el juego sea convexo, y este juego ni siquiera es superaditivo. Además, el valor de Shapley se calcula sobre el juego interno de cada coalición, mientras que el núcleo se comprueba con todas las unidades libres de la ronda. H3 supone que la inestabilidad nace dentro de la coalición; en este dominio procede sobre todo de la competencia externa.
