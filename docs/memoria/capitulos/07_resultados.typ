#import "../plantilla.typ": *

= Resultados <cap-resultados>

== Resultados obtenidos

=== Estabilidad del reparto (H3) <sec-resultados-h3>

La @tab-h3-nucleo muestra los resultados del escenario de la @sec-escenario-h3, sumando las 30 semillas. Las unidades con incentivo son la media por ronda, y el incentivo máximo, la media de los máximos de cada ejecución.

#figure(
  table(
    columns: (1.25fr, 1.15fr, 1.25fr, 1.05fr, 1.05fr),
    align: (left, center, center, center, center),
    table.header[Criterio][Rondas en el núcleo][Respecto a las que admiten un reparto estable][Unidades con incentivo][Incentivo máximo],
    table.cell(colspan: 5)[_Polivalentes: 201 rondas; en 112 (55,7 %) existe algún reparto estable_],
    [Igualitario], [68 (33,8 %)], [60,7 %], [3,17], [5,63],
    [Proporcional], [66 (32,8 %)], [58,9 %], [3,19], [5,73],
    [Shapley], [70 (34,8 %)], [62,5 %], [3,12], [5,40],
    table.cell(colspan: 5)[_Especializadas: 101 rondas; en 94 (93,1 %) existe algún reparto estable_],
    [Igualitario], [25 (24,8 %)], [26,6 %], [2,86], [3,97],
    [Proporcional], [25 (24,8 %)], [26,6 %], [2,86], [3,97],
    [Shapley], [25 (24,8 %)], [26,6 %], [2,85], [3,94],
  ),
  caption: [Pertenencia al núcleo e incentivo para desviarse según el criterio de reparto (8 unidades, 15 focos, estrategia exhaustiva).],
) <tab-h3-nucleo>

La @tab-h3-interna recoge las medidas que se calculan en cada coalición por separado. La última columna indica cuántos repartos son idénticos al igualitario, y se ha obtenido comparando los pagos que muestra la traza de cada ejecución.

#figure(
  table(
    columns: (1.25fr, 1.35fr, 0.9fr, 1.3fr),
    align: (left, center, center, center),
    table.header[Criterio][Estables dentro de la coalición][Gini medio][Iguales al igualitario],
    table.cell(colspan: 4)[_Polivalentes: 264 repartos_],
    [Igualitario], [229 (86,7 %)], [0], [—],
    [Proporcional], [227 (86,0 %)], [0,050], [185 (70,1 %)],
    [Shapley], [242 (91,7 %)], [0,038], [216 (81,8 %)],
    table.cell(colspan: 4)[_Especializadas: 115 repartos_],
    [Igualitario], [114 (99,1 %)], [0], [—],
    [Proporcional], [114 (99,1 %)], [0], [115 (100 %)],
    [Shapley], [115 (100 %)], [0,008], [110 (95,7 %)],
  ),
  caption: [Estabilidad interna y equidad según el criterio de reparto. El índice de Gini excluye 4 repartos de Shapley con algún pago negativo, todos con unidades polivalentes.],
) <tab-h3-interna>

== Análisis

=== Por qué el valor de Shapley apenas mejora la estabilidad

Los tres criterios obtienen casi los mismos resultados. Con unidades polivalentes, Shapley está en el núcleo en 70 rondas y el igualitario en 68; con especializadas, ambos en 25. Hay tres causas.

*Shapley suele coincidir con el igualitario.* Ocurre en el 81,8 % de los repartos con unidades polivalentes y en el 95,7 % con especializadas. Las coaliciones son minimales, así que casi nunca hay un subgrupo que pueda resolver un foco por su cuenta. Sin esas alternativas, todos los miembros son igual de imprescindibles y el valor de Shapley les da lo mismo.

*La inestabilidad viene de fuera de la coalición.* Con unidades especializadas, los 115 repartos de Shapley son estables dentro de su coalición. Sin embargo, 76 de las 101 rondas quedan fuera del núcleo. En ellas, por tanto, quien bloquea el reparto no es un subgrupo de la coalición, sino un grupo con alguna unidad ajena, libre o de otra coalición, o bien la coalición entera, si le conviene otro foco. Tampoco se debe a que el núcleo esté vacío, porque en 69 de esas 76 rondas existía un reparto estable.

#ejemplo[
  *Ejemplo.* Un incendio de valor 6 necesita un sanitario y un bombero, y a tiempo solo pueden llegar un bombero $b$ y dos sanitarios iguales, $s_1$ y $s_2$. Se forma ${s_1, b}$. Ninguno de los dos puede resolver el foco solo, así que Shapley da 3 a cada uno, igual que el criterio igualitario. Pero ${s_2, b}$ también puede resolverlo y recibe $0 + 3 < 6$, por lo que bloquea el reparto. El único reparto estable es $x_b = 6$, $x_(s_1) = x_(s_2) = 0$: como los sanitarios son intercambiables, compiten entre ellos y todo el valor es para la unidad escasa.
]

El núcleo premia la escasez de una unidad en toda la zona, mientras que el juego interno solo mide lo imprescindible que es dentro de su coalición. El valor de Shapley de ese juego no puede saber que $s_1$ es sustituible.

*A veces no existe ningún reparto estable.* Con unidades polivalentes sucede en 89 de las 201 rondas (44,3 %), y en ellas ningún criterio puede pertenecer al núcleo. Con especializadas solo ocurre en 7 de 101. Una unidad polivalente puede formar parte de más coaliciones alternativas, de modo que hay más grupos que satisfacer a la vez con el mismo valor.

Donde sí se nota la ventaja de Shapley es dentro de la coalición. Con unidades polivalentes, la proporción de repartos internamente estables sube del 86,7 % al 91,7 %. En las 30 semillas, nunca obtiene menos repartos de este tipo que el igualitario, y obtiene más en 8.

== Comparación con la teoría

=== Contraste de H3

*H3 no se confirma.* Las diferencias van en el sentido previsto, pero son demasiado pequeñas para sostener la hipótesis:

- *Pertenencia al núcleo:* Shapley solo supera al igualitario en 1 de las 30 semillas con unidades polivalentes, y en ninguna con especializadas.
- *Unidades con incentivo para desviarse:* el total baja de 637 a 628 con polivalentes (un 1,4 %) y de 289 a 288 con especializadas.

El resultado no contradice la teoría. La condición habitual para garantizar que el valor de Shapley pertenece al núcleo es que el juego sea convexo, y este juego ni siquiera es superaditivo. Además, el valor de Shapley se calcula sobre el juego interno de cada coalición, mientras que el núcleo se comprueba con todas las unidades libres de la ronda. H3 supone que la inestabilidad nace dentro de la coalición; en este dominio procede sobre todo de la competencia externa.
