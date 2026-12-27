#import "../plantilla.typ": *

= Estado del arte <cap-estado-arte>

== Revisión bibliográfica

La formación de coaliciones es un área muy estudiada en sistemas multiagente, con aplicaciones en mercados eléctricos, logística y gestión de desastres @sarkar2022. La revisión no pretende cubrirla entera. Sigue los cuatro componentes del problema tal como se presentaron en la @sec-descripcion: agrupar a los agentes, asignar cada grupo a una tarea, respetar las restricciones de espacio y tiempo, y repartir el valor de forma estable. Para cada componente se indica qué aporta la literatura y qué deja sin cubrir, y lo que queda sin cubrir lleva al siguiente apartado.

=== Agrupar: generación de estructuras de coaliciones

El primer componente es el problema CSG puro, en el que solo hay que decidir la partición. La revisión de Rahwan et al. @rahwan2015 organiza los algoritmos en cuatro familias, que son las que este trabajo compara:

- La *programación dinámica* garantiza el óptimo, pero no ofrece ninguna solución hasta terminar. IDP @rahwan2008 reduce su coste evitando evaluar divisiones innecesarias, a costa de almacenar una tabla con un valor por cada coalición, es decir, con memoria exponencial.
- Los *algoritmos _anytime_*, como IP @rahwan2009, dividen el espacio de particiones en subespacios según los tamaños de las coaliciones y calculan una cota superior de cada uno. Así pueden devolver en cualquier momento la mejor solución encontrada junto con una garantía de su distancia al óptimo.
- Los *híbridos* combinan ambas ideas y son actualmente los métodos exactos más rápidos @taguelmimt2023 @taguelmimt2024.
- Las *heurísticas* renuncian a la optimalidad a cambio de velocidad.

Incluso los métodos exactos más avanzados se evalúan con unas pocas decenas de agentes @taguelmimt2024. Por eso el diseño experimental usa 8 unidades para obtener el óptimo de referencia y 15 y 25 para estudiar el comportamiento de los métodos aproximados. Todos estos algoritmos, sin embargo, suponen que el valor de una coalición es fijo, mientras que en nuestro problema depende de la tarea.

=== Asignar: coaliciones con tareas

La literatura de SCSGA aborda justamente esa dependencia. Präntare y Heintz @prantare2020 formulan el problema con un valor por cada par coalición–tarea, proponen un algoritmo _anytime_ óptimo y lo comparan con una estrategia voraz y otra aleatoria, el mismo tipo de líneas base que se emplean aquí. Trabajos posteriores muestran que las heurísticas escalan a instancias muy grandes @prantare2021. Biswas et al. @biswas2025 usan además el mismo criterio de cobertura que este trabajo (una tarea se cumple cuando la suma de capacidades alcanza un vector de requisitos) y observan que optimizar solo el coste de la asignación deja muchas tareas sin satisfacer. Lo que ninguno de estos trabajos considera es dónde están los agentes ni cuándo vencen las tareas.

=== Respetar el espacio y el tiempo: CFSTP

Ramchurn et al. @ramchurn2010 son la referencia de este componente por tres motivos. Son los primeros en formular el problema de formación de coaliciones con restricciones espaciales y temporales (CFSTP), que es el que define el enunciado. Lo plantean precisamente para la respuesta ante desastres, con el simulador RoboCup Rescue como caso de estudio. Y su formulación, en la que los agentes se desplazan formando y disolviendo equipos para completar tareas con plazo, es la que adoptan los trabajos posteriores sobre el tema. Demuestran que el problema es NP-difícil, proponen un modelo de programación entera solo tratable para instancias muy pequeñas y heurísticas _anytime_ para las demás. Su modelo difiere del nuestro en dos aspectos: las tareas tienen una carga de trabajo en lugar de un vector de requisitos, y todos los agentes se mueven a la misma velocidad. Este trabajo combina la condición de cobertura de @biswas2025 con el desplazamiento y los plazos de CFSTP.

Otros trabajos completan aspectos concretos del mismo escenario. Diehl y Adams @diehl2025 concluyen que las subastas y los juegos hedónicos son los mecanismos más fácilmente trasladables a colectivos de robots con comunicación limitada, lo que justifica incluir el coste de comunicación como métrica. Gosrich et al. @gosrich2025 reasignan coaliciones durante la ejecución para hacer frente a fallos, idea relacionada con la tasa de fallo de este trabajo. Ninguno de estos trabajos, sin embargo, se ocupa de cómo repartir el valor obtenido.

=== Repartir: valor y estabilidad

El último componente procede de la teoría de juegos cooperativos. El valor de Shapley @shapley1953 y el núcleo @chalkiadakis2011 son los conceptos de solución de referencia para el reparto y la estabilidad, respectivamente, y ya se presentaron en el Capítulo II. La literatura reciente se ha centrado en su cálculo aproximado. El valor de Shapley se estima por muestreo de permutaciones con cotas sobre el error @rozemberczki2022, pero la aproximación pierde las propiedades axiomáticas que justifican su uso @rozemberczki2022 y puede atribuir mérito a jugadores irrelevantes @fryer2021. Cipolina-Kun @cipolina2025 es de los pocos trabajos que estudian el reparto en coaliciones con restricciones de proximidad y tiempo, aunque en el dominio del transporte compartido. En general, la estabilidad se analiza al margen de cómo se forman las coaliciones.

=== Enfoques alternativos considerados

Se consideraron, y se descartaron, dos líneas que tratan el problema de forma distinta. El *aprendizaje por refuerzo*, que modela la formación de coaliciones como un proceso de decisión en el que se fusionan grupos @shi2026 o se negocian de forma descentralizada @cipolina2025, requiere entrenamiento previo, no garantiza la calidad de la solución y dificulta relacionar el modelo formal con el comportamiento observado. Los *juegos hedónicos con agentes basados en modelos de lenguaje* @guo2026 suponen que cada agente tiene preferencias sobre sus compañeros, mientras que aquí el valor lo determinan las tareas completadas. Además, su no determinismo comprometería la reproducibilidad de los experimentos.

== Soluciones existentes

La @tab-comparativa resume la revisión. Cada fila es un trabajo o familia de trabajos y cada columna uno de los aspectos que el problema exige tratar a la vez:

- *Asignación de tareas:* si el valor de una coalición depende de la tarea que se le asigna.
- *Requisitos por capacidades:* si las tareas exigen un vector de capacidades que la coalición debe cubrir.
- *Restricciones espaciales y temporales:* si se modelan los desplazamientos y los plazos.
- *Reparto del valor:* si se estudia cómo repartir lo obtenido y su estabilidad.

La última columna indica el enfoque de resolución empleado. «Parcial» significa que el aspecto se trata de forma simplificada.

#figure(
  table(
    columns: (1.45fr, 1fr, 1fr, 1fr, 1fr, 1.95fr),
    align: (left, center, center, center, center, left),
    table.header[Trabajo][Asignación de tareas][Requisitos por capacidades][Restricc. espaciales y temporales][Reparto del valor][Enfoque de resolución],
    [CSG @rahwan2008 @rahwan2009 @taguelmimt2023 @taguelmimt2024], [No], [No], [No], [No], [Programación dinámica, _anytime_ e híbridos],
    [SCSGA @prantare2020 @prantare2021], [Sí], [No], [No], [No], [_Anytime_ óptimo y heurísticas],
    [Biswas et al. @biswas2025], [Sí], [Sí], [No], [No], [Heurística en dos fases],
    [CFSTP @ramchurn2010], [Sí], [No], [Sí], [No], [Programación entera y heurísticas _anytime_],
    [Diehl y Adams @diehl2025], [Sí], [Sí], [Parcial], [No], [Comparativa de algoritmos para colectivos],
    [Gosrich et al. @gosrich2025], [Sí], [No], [Sí], [No], [Flujo en redes con reasignación _online_],
    [Cipolina-Kun @cipolina2025], [Parcial], [No], [Sí], [Sí], [Aproximación y aprendizaje por refuerzo],
    [Reparto @shapley1953 @chalkiadakis2011 @rozemberczki2022 @fryer2021], [No], [No], [No], [Sí], [Valor de Shapley y aproximaciones],
    [BRIDGE @shi2026], [No], [No], [No], [No], [Aprendizaje por refuerzo],
    table.hline(stroke: 1.2pt + luma(120)),
    [*Este trabajo*], [*Sí*], [*Sí*], [*Sí*], [*Sí*], [*Exhaustiva, IDP, IP _anytime_, voraz, Contract Net y aleatoria*],
  ),
  caption: [Aspectos del problema tratados por cada trabajo revisado.],
) <tab-comparativa>

Los trabajos de la tabla se han agrupado según los aspectos del problema que tratan, y no por orden cronológico. Los problemas CSG resuelven bien la partición, pero sin tareas; SCSGA añade la asignación de tareas y, en el caso de @biswas2025, los requisitos por capacidades, pero sin espacio ni tiempo; CFSTP añade el espacio y el tiempo, pero no analiza el reparto; y los trabajos sobre reparto lo estudian de forma aislada. Ninguna fila anterior a la de este trabajo recoge los cuatro aspectos descritos en la tabla.

== Huecos de investigación identificados

A partir de la tabla y de las líneas de trabajo futuro que señalan los propios autores, se identifican cuatro problemas abiertos. Para cada uno se indica en qué medida lo aborda este trabajo.

+ *Estabilidad de las coaliciones formadas con restricciones espaciales y temporales.* Es lo que se deduce de la columna de reparto de la @tab-comparativa: los trabajos que modelan desplazamientos y plazos @ramchurn2010 @gosrich2025 no analizan el reparto, y los que se centran en el reparto @shapley1953 @chalkiadakis2011 @rozemberczki2022 no modelan esas restricciones. La excepción es Cipolina-Kun @cipolina2025, que trata ambos aspectos en el transporte compartido, pero sin requisitos por capacidades. _Lo aborda este trabajo_, que mide la pertenencia al núcleo de los tres criterios de reparto sobre coaliciones formadas en CFSTP, apoyándose en la Propiedad 2 para que la comprobación sea tratable.
+ *Soluciones descentralizadas para escenarios dinámicos.* Los autores de CFSTP lo señalan como trabajo futuro @ramchurn2010, y @diehl2025 muestra que existen composiciones de colectivos para las que ningún algoritmo evaluado resulta viable. _Lo aborda parcialmente este trabajo_, que compara la variante centralizada con una descentralizada basada en Contract Net en calidad, plazos y número de mensajes, en un escenario en el que los focos aparecen a lo largo del tiempo.
+ *Fiabilidad del valor de Shapley aproximado.* Según @rozemberczki2022, el principal problema abierto es que las propiedades que justifican el uso del valor de Shapley dejan de cumplirse al aproximarlo. _Lo aborda parcialmente este trabajo._ Gracias a la Propiedad 1, las coaliciones que se reparten un foco son minimales y pequeñas (de 2 a 9 miembros en las instancias previstas, porque cada foco requiere 2 o 3 especialidades y cada requisito se cubre con 3 unidades como máximo), de modo que el valor exacto es calculable. Esto permite medir el error de la aproximación por muestreo en función del número de permutaciones y comprobar si ese error cambia la conclusión sobre la estabilidad. No se pretende resolver el problema en general, que afecta a juegos con muchos jugadores.
+ *Tareas que no pueden satisfacerse.* @biswas2025 plantea como línea futura qué hacer con las tareas que quedan sin cubrir cuando no hay recursos suficientes. En este trabajo esas tareas se modelan (la asignación $sigma$ puede dejar focos sin coalición y se mide el porcentaje de focos resueltos), pero no se propone ninguna estrategia específica para ellas, como la atención parcial o la priorización dinámica. _Queda fuera del alcance._
