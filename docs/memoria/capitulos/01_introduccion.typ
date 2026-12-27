#import "../plantilla.typ": *

= Introducción <cap-introduccion>

== Motivación

En las primeras horas tras una catástrofe urbana, el factor que más condiciona el número de víctimas que pueden salvarse no suele ser la cantidad total de recursos disponibles, sino lo bien que se reparten. Los servicios de emergencia llegan a una ciudad en la que los focos aparecen de forma escalonada y en lugares que no se conocían de antemano, y cada decisión de enviar una unidad a un sitio implica que esa unidad no estará disponible para otro foco durante un tiempo. Una mala decisión temprana (por ejemplo, concentrar demasiadas unidades en el primer foco notificado) puede dejar sin cobertura un foco más grave que aparece minutos después.

A esta dificultad se suma que los focos no se resuelven con un único tipo de unidad. Un edificio derrumbado necesita perros para localizar a las víctimas, equipos de excarcelación para liberarlas y sanitarios para estabilizarlas; un incendio con heridos necesita bomberos y sanitarios. Las unidades pertenecen además a organismos distintos (servicios sanitarios, bomberos, protección civil, fuerzas de seguridad), cada uno con sus propios intereses y con la necesidad de justificar el uso de sus recursos. Por ello no basta con encontrar una buena agrupación: también hay que reconocer de forma razonable lo que aporta cada unidad, porque una agrupación que un organismo percibe como injusta tiende a no respetarse en la práctica.

Este trabajo estudia cómo automatizar esas decisiones. El interés no es solo práctico: el problema reúne en un único escenario varias cuestiones centrales de los sistemas multiagente (cómo se agrupan agentes con capacidades complementarias, cómo se reparte el beneficio común y qué se gana o se pierde al decidir de forma centralizada o descentralizada) y permite contrastarlas experimentalmente.

== Descripción del problema <sec-descripcion>

El problema se puede describir sin hacer referencia a ninguna técnica concreta, indicando qué información se tiene, qué hay que decidir y qué hace difícil la decisión.

*Información disponible:* se dispone de un conjunto de unidades de rescate. De cada una se conoce qué es capaz de aportar en cada una de las cinco especialidades consideradas (atención sanitaria, extinción, búsqueda canina, excarcelación y reconocimiento aéreo), dónde se encuentra y a qué velocidad se desplaza. Una unidad puede dominar varias especialidades, pero dentro de un grupo solo ejerce una de ellas: el *rol* que se le asigna en ese grupo. A lo largo del tiempo aparecen focos de emergencia. De cada foco se conoce qué necesita en cada especialidad para poder resolverse, dónde está, el instante límite a partir del cual ya no tiene sentido atenderlo y cuánto vale resolverlo.

*Decisiones:* cada vez que aparecen focos nuevos, o que se liberan unidades y quedan focos por atender, hay que decidir tres cosas: (1) cómo se agrupan las unidades libres y qué rol desempeña cada una en su grupo, (2) a qué foco se envía cada grupo, sabiendo que un grupo atiende un solo foco a la vez y un foco lo atiende un solo grupo, y (3) cómo se reparte entre los miembros de cada grupo el valor del foco resuelto. Una buena decisión maximiza el valor total de los focos resueltos dentro de plazo y produce repartos que ningún subgrupo de unidades preferiría romper.

*Dificultades:* tres características hacen que el problema no sea trivial:

- *Explosión combinatoria:* El número de formas de agrupar $n$ unidades es el número de Bell $B_n$, existen 4140 formas de agrupar 8 unidades, unos $"1,4" dot 10^9$ para 15 y unos $"4,6" dot 10^18$ para 25. Además, a cada agrupación hay que asociar una asignación de roles y otra de focos.
- *El tamaño no garantiza el éxito:* Como las unidades están dispersas, un grupo llega al foco cuando llega su miembro más lejano. Añadir una unidad lejana a un grupo que ya cubría los requisitos puede hacer que llegue tarde, y fusionar dos grupos que podían atender dos focos distintos produce un grupo que solo puede atender uno.
- *Dinamismo:* Los focos aparecen a lo largo del tiempo, las unidades ocupadas quedan en otra posición cuando se liberan y algunas pueden fallar. En una emergencia real, además, la decisión debe tomarse rápido, porque el tiempo de cálculo consume parte del plazo de los focos.

#ejemplo[
  *Ejemplo ilustrativo:* Las especialidades posibles son: sanitaria, extinción, canina, excarcelación y aérea. Hay cinco unidades y estas se mueven una casilla por minuto en una cuadrícula: $u_1$ sanitario en $(0,1)$ con capacidad $(2,0,0,0,0)$; $u_2$ en $(2,1)$ con $(1,3,0,0,0)$, que puede actuar como sanitario o como bombero; $u_3$ sanitario en $(9,7)$ con $(2,0,0,0,0)$; $u_4$ canino en $(8,9)$ con $(0,0,2,0,0)$; y $u_5$ excarcelación en $(9,8)$ con $(0,0,0,3,0)$. Aparecen dos focos en el minuto 0: un incendio $t_1$ en $(1,1)$ que necesita $(1,2,0,0,0)$, con plazo en el minuto 3 y valor 6, y un derrumbe $t_2$ en $(9,9)$ que necesita $(1,0,1,2,0)$, con plazo en el minuto 4 y valor 8. Aunque el vector de $u_2$ supera por sí solo los requisitos del incendio, $u_2$ no puede resolverlo sin ayuda, porque en un mismo grupo solo puede ejercer un rol: como bombero aporta $(0,3,0,0,0)$ y como sanitario $(1,0,0,0,0)$. La mejor decisión es enviar ${u_1, u_2}$ al incendio, con $u_1$ de sanitario y $u_2$ de bombero (llegan en 1 minuto), y ${u_3, u_4, u_5}$ al derrumbe (llegan en 2 minutos), con un valor total de 14. Juntar las cinco unidades en un único grupo sería peor: cubriría los requisitos de ambos focos, pero solo podría atender uno de ellos y obtendría como mucho 8.
]

== Escenario de trabajo

Para poder experimentar, el escenario anterior se concreta en una zona de catástrofe representada como una cuadrícula. Las unidades se desplazan por las calles, por lo que el tiempo de viaje se calcula con la distancia de Manhattan dividida por la velocidad de cada unidad. Cada unidad tiene un vector de capacidades con valores enteros entre 0 y 5, uno por especialidad. Las especialidades con valor positivo son los roles que la unidad puede desempeñar (sanitario, bombero, canino, excarcelación o dron): una unidad especializada tiene un único rol posible y una polivalente, varios. Por decisión de diseño, en cada coalición la unidad adopta *un solo rol*, que actúa como una máscara sobre su vector de capacidades: solo cuenta la componente de ese rol y las demás se anulan. La misma unidad puede desempeñar roles distintos en coaliciones distintas a lo largo de la simulación. Esta restricción refleja que una unidad no puede, por ejemplo, extinguir un incendio y atender a un herido a la vez.

La simulación avanza por *rondas*. Se abre una ronda cada vez que aparecen focos nuevos, y también cuando se libera alguna unidad y quedan focos pendientes. En ella solo intervienen las unidades libres y los focos pendientes, tanto los nuevos como los que no se pudieron atender en rondas anteriores. Las unidades asignadas quedan ocupadas hasta que se cierra su foco o se disuelve su coalición, momento en que vuelven a estar disponibles en la posición en la que se encuentran. El reloj de la simulación se detiene mientras se forman las coaliciones, de modo que el tiempo de cálculo no consume plazo: se mide aparte, como una métrica más, para que el valor obtenido no dependa del ordenador en el que se ejecuta. Con una cierta tasa, algunas unidades fallan durante la ejecución, lo que permite estudiar la robustez de cada estrategia.

El valor de cada foco no lo produce la coalición que lo atiende, sino que se *asigna* al foco en el momento de su aparición. Representa la prioridad que el centro de mando le concede según la estimación de víctimas y su gravedad, de forma análoga al triaje sanitario. Esta estimación es subjetiva en la realidad, pero dentro del modelo es un dato objetivo y conocido: cualquier coalición que resuelva el foco a tiempo obtiene el mismo valor, y una coalición que llega tarde o no cubre los requisitos no obtiene nada. En los experimentos los valores son enteros elegidos al azar entre 1 y 10, todos con la misma probabilidad.

== Objetivos

=== Objetivo general

Determinar qué estrategia de formación de coaliciones y qué criterio de reparto conviene emplear para coordinar unidades de rescate heterogéneas en un escenario con plazos y desplazamientos, caracterizando el compromiso entre la calidad de la solución, el tiempo necesario para obtenerla, el coste de comunicación y la estabilidad de las coaliciones resultantes.

=== Objetivos específicos

+ *Modelo formal.* Formular el problema como un juego cooperativo con asignación de tareas y restricciones espaciales y temporales, y demostrar las propiedades del modelo que permiten reducir la búsqueda: la no superaditividad, la suficiencia de las coaliciones minimales y la posibilidad de verificar el núcleo considerando solo esas coaliciones.
+ *Comparación justa de algoritmos.* Implementar las seis estrategias sobre el mismo modelo y la misma comprobación de factibilidad, de forma que las diferencias medidas se deban solo a la estrategia de búsqueda.
+ *Calidad frente a tiempo.* Medir, para 8, 15 y 25 unidades, la razón entre el valor obtenido y el óptimo (allí donde el óptimo es calculable), el tiempo hasta la primera solución válida, la evolución de la calidad del algoritmo _anytime_ y el consumo de memoria de IDP.
+ *Centralizado frente a descentralizado.* Comparar el centro de coordinación con la negociación directa entre unidades en valor obtenido, porcentaje de focos resueltos en plazo y número de mensajes intercambiados.
+ *Estabilidad del reparto.* Comparar los tres criterios de reparto según el porcentaje de soluciones cuyo reparto pertenece al núcleo, el número de unidades que ganarían desviándose y la equidad del reparto, y cuantificar el error que introduce aproximando el valor de Shapley por muestreo.
+ *Dimensión organizativa.* Implementar el sistema en JaCaMo de forma que cada coalición sea un grupo Moise cuyas obligaciones venzan con el plazo del foco, y evaluar el comportamiento del sistema ante fallos de unidades.

=== Hipótesis

Las hipótesis de partida, que la evaluación debe confirmar o refutar, son:

- *H1.* IDP alcanza el óptimo con varios órdenes de magnitud menos de tiempo que la enumeración exhaustiva, pero su consumo de memoria lo limita antes que su tiempo de ejecución.
- *H2.* El algoritmo _anytime_ alcanza el 90 % del valor óptimo en menos del 5 % de su tiempo total de ejecución, lo que lo hace preferible en un dominio con plazos.
- *H3.* El reparto según el valor de Shapley pertenece al núcleo con más frecuencia que el reparto igualitario, y reduce el número de unidades con incentivo para desviarse.

== Estructura del documento

El Capítulo II sitúa el trabajo dentro del área de _MAS Foundations_, introduce los conceptos de teoría de juegos cooperativos necesarios a partir del problema descrito y construye el modelo formal. El Capítulo III revisa la literatura siguiendo los cuatro componentes del problema (agrupar, asignar, respetar el espacio y el tiempo, y repartir) e identifica qué queda sin resolver. El Capítulo IV presenta el diseño de la solución: arquitectura JaCaMo, agentes, entorno, organización, protocolos de interacción, modelos INGENIAS y diseño de la evaluación. El Capítulo V describe su implementación en Jason, CArtAgO y Moise. El Capítulo VI define los escenarios experimentales, el Capítulo VII expone los resultados y los compara con la teoría, y el Capítulo VIII discute las fortalezas y las limitaciones del trabajo. El Capítulo IX recoge las conclusiones y el trabajo futuro. Los anexos incluyen código relevante, diagramas, experimentos adicionales y el manual de ejecución.
