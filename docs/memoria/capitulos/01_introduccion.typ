#import "../plantilla.typ": *

= Introducción <cap-introduccion>

== Motivación

En la respuesta a una catástrofe urbana, como un terremoto o una inundación, aparecen focos de emergencia en distintos puntos de la ciudad, y cada unidad de rescate que se envía a uno deja de estar disponible para los demás durante un tiempo. Como no se sabe dónde ni cuándo aparecerán los siguientes, una mala decisión temprana puede dejar sin cobertura un foco más grave que surge minutos después. Además, cada foco necesita unidades de varios tipos: un edificio derrumbado requiere perros para localizar a las víctimas, equipos de excarcelación para liberarlas y sanitarios para estabilizarlas. Hay que decidir, por tanto, qué grupos formar y a dónde enviarlos.

Tomar estas decisiones a mano es difícil. Las formas de agrupar las unidades se multiplican con cada una que se añade, hay que tener en cuenta a la vez capacidades, distancias y plazos, y la decisión se debe repetir cada vez que aparece un foco o se libera una unidad, cuando cada minuto de deliberación acorta el plazo de los focos. De ahí surge la necesidad de *automatizar la formación de coaliciones* con un sistema que encuentre agrupaciones de calidad en poco tiempo y se adapte a los cambios, un problema que los sistemas multiagente ya han abordado en la respuesta ante desastres @ramchurn2010.

Ese sistema no puede limitarse a buscar la agrupación más eficaz. Las unidades pueden pertenecer a organismos distintos, cada uno con sus propios intereses, y si uno de ellos percibe que no se reconoce lo que aporta, tiene motivos para no colaborar. Por eso este trabajo estudia a la vez cómo formar los grupos y cómo repartir entre sus miembros el valor obtenido.

== Contexto <sec-descripcion>

El dominio es una zona de catástrofe urbana, representada como una cuadrícula, en la que aparecen focos de emergencia a lo largo del tiempo y actúan unidades de rescate heterogéneas.

*Unidades:* de cada una se conoce su posición, su velocidad y lo que puede aportar en cinco especialidades: atención sanitaria, extinción, búsqueda canina, excarcelación y reconocimiento aéreo. Una unidad puede dominar varias, pero dentro de un grupo solo ejerce una, su *rol*, porque no puede, por ejemplo, extinguir un incendio y atender a un herido a la vez. En otro grupo puede desempeñar un rol distinto. Las unidades también pueden averiarse mientras se desplazan.

*Focos:* de cada uno se conoce su ubicación, qué necesita en cada especialidad, el plazo a partir del cual ya no tiene sentido atenderlo y su valor. El valor representa la prioridad que le concede el centro de mando según las víctimas estimadas y su gravedad, de forma análoga al triaje sanitario. Solo se obtiene si el grupo enviado cubre los requisitos y llega a tiempo.

*Decisiones:* se toman por *rondas*. Se abre una cada vez que aparecen focos, o cuando se liberan unidades y quedan focos por atender. En cada ronda hay que decidir (1) cómo se agrupan las unidades libres y qué rol desempeña cada una, (2) a qué foco se envía cada grupo, sabiendo que un grupo atiende un solo foco a la vez y un foco lo atiende un solo grupo, y (3) cómo se reparte entre los miembros de cada grupo el valor del foco resuelto. Una buena decisión maximiza el valor de los focos resueltos dentro de plazo y produce repartos que ningún subgrupo preferiría romper.

*Dificultades:*

- *Explosión combinatoria:* el número de formas de agrupar $n$ unidades es el número de Bell $B_n$: 4140 para 8 unidades, unos $"1,4" dot 10^9$ para 15 y unos $"4,6" dot 10^18$ para 25. A cada agrupación hay que asociarle, además, una asignación de roles y otra de focos.
- *El tamaño no garantiza el éxito:* un grupo llega al foco cuando llega su último miembro, así que añadir una unidad lejana puede hacer que llegue tarde. Además, fusionar dos grupos que podían atender dos focos produce uno que solo puede atender uno.
- *Dinamismo:* no se conocen los focos futuros, las unidades cambian de posición y algunas se averían, así que una buena decisión en una ronda puede no serlo para las siguientes.

#ejemplo[
  *Ejemplo ilustrativo:* hay cinco unidades que se mueven una casilla por minuto. Las capacidades y los requisitos se indican en el orden (sanitaria, extinción, canina, excarcelación, aérea): $u_1$ en $(0,1)$ con capacidad $(2,0,0,0,0)$; $u_2$ en $(2,1)$ con $(1,3,0,0,0)$; $u_3$ en $(9,7)$ con $(2,0,0,0,0)$; $u_4$ en $(8,9)$ con $(0,0,2,0,0)$; y $u_5$ en $(9,8)$ con $(0,0,0,3,0)$. En el minuto 0 aparecen dos focos: un incendio $t_1$ en $(1,1)$ que necesita $(1,2,0,0,0)$, con plazo en el minuto 3 y valor 6, y un derrumbe $t_2$ en $(9,9)$ que necesita $(1,0,1,2,0)$, con plazo en el minuto 4 y valor 8.

  Aunque las capacidades de $u_2$ superan los requisitos del incendio, no puede resolverlo sin ayuda, porque solo ejerce un rol: como bombero aporta $(0,3,0,0,0)$ y como sanitario $(1,0,0,0,0)$. La mejor decisión es enviar ${u_1, u_2}$ al incendio, con $u_1$ de sanitario y $u_2$ de bombero (llegan en 1 minuto), y ${u_3, u_4, u_5}$ al derrumbe (llegan en 2 minutos), con un valor total de 14. Un único grupo con las cinco unidades solo podría atender un foco, por lo que obtendría como mucho 8.
]

== Objetivos

=== Objetivo general

Determinar qué estrategia de formación de coaliciones y qué criterio de reparto conviene emplear para coordinar unidades de rescate heterogéneas en un escenario con plazos y desplazamientos, caracterizando el compromiso entre la calidad de la solución, el tiempo necesario para obtenerla, el coste de comunicación y la estabilidad de las coaliciones resultantes.

=== Objetivos específicos

+ *Modelo formal.* Formular el problema como un juego cooperativo con asignación de tareas y restricciones espaciales y temporales, y demostrar las propiedades que permiten reducir la búsqueda.
+ *Comparación justa de algoritmos.* Implementar las seis estrategias sobre el mismo modelo y la misma comprobación de factibilidad, para que las diferencias se deban solo a la búsqueda.
+ *Calidad frente a tiempo.* Medir, para 8, 15 y 25 unidades, la calidad respecto al óptimo, el tiempo de cómputo, la evolución del algoritmo _anytime_ y el consumo de memoria.
+ *Centralizado frente a descentralizado.* Comparar el centro de coordinación con la negociación directa entre unidades en valor obtenido, focos resueltos en plazo y mensajes intercambiados.
+ *Estabilidad del reparto.* Comparar los tres criterios de reparto según su pertenencia al núcleo, el incentivo para desviarse y la equidad, y medir el error de aproximar el valor de Shapley por muestreo.
+ *Dimensión organizativa.* Implementar cada coalición como un grupo Moise cuyas obligaciones venzan con el plazo del foco, y evaluar el comportamiento del sistema ante fallos de unidades.

=== Hipótesis

- *H1.* IDP alcanza el óptimo con varios órdenes de magnitud menos de tiempo que la enumeración exhaustiva, pero su consumo de memoria lo limita antes que su tiempo de ejecución.
- *H2.* El algoritmo _anytime_ alcanza el 90 % del valor óptimo en menos del 5 % de su tiempo total de ejecución, lo que lo hace preferible en un dominio con plazos.
- *H3.* El reparto según el valor de Shapley pertenece al núcleo con más frecuencia que el reparto igualitario, y reduce el número de unidades con incentivo para desviarse.
