#import "../plantilla.typ": *

= Diagramas completos <anexo-diagramas>

== Diagramas UML

Los diagramas de clases recogen el código Java del sistema. Omiten los detalles privados que no ayudan a entender el diseño y los métodos de acceso que Java genera para cada `record`. Los métodos subrayados son estáticos.

La @fig-uml-modelo muestra el modelo del dominio y las estrategias de formación de coaliciones. `Factibilidad` reúne la comprobación que comparten todas ellas: la acción interna `formar` la usa para enumerar las coaliciones minimales y se las pasa a la estrategia elegida, que solo decide cuáles se asignan. `Optimo` parte de las mismas coaliciones para calcular el valor máximo de la ronda, pero no es una estrategia.

Las clases de IDP e IP corresponden a las versiones de la @tab-versiones. `Ronda` prepara los datos de la ronda y `JuegoConjunto` los convierte en un juego con los focos como jugadores. `FocoAFoco` recibe al crearse el algoritmo que aplica, el de `Idp` o el de `IpAnytime`. El símbolo `~` indica que un elemento solo es visible dentro del paquete.

#figure(
  image("../figuras/uml_modelo.svg", width: 100%),
  caption: [Diagrama de clases del modelo del dominio y de las estrategias implementadas.],
) <fig-uml-modelo>

La @fig-uml-artefactos contiene los artefactos CArtAgO. En ella, `obs` indica una propiedad observable, `op` una operación que invocan los agentes y `link` una operación enlazada, que solo puede invocar otro artefacto. `Grabadora` solo se crea si se graba la ejecución. Como es una ayuda visual, ni ella ni el agente `observador` aparecen en los diagramas INGENIAS.

#figure(
  image("../figuras/uml_artefactos.svg", width: 100%),
  caption: [Diagrama de clases de los artefactos.],
) <fig-uml-artefactos>

La @fig-uml-reparto detalla el reparto del valor. `CalculadoraShapley` crea el criterio configurado y mide el resultado con `Estabilidad`, `RepartoEstable` y `Medidas`. Las dos versiones del valor de Shapley comparten el cálculo del valor de cada subgrupo, que está en `JuegoInterno`. `Estabilidad` usa ese mismo juego para comprobar la estabilidad interna (@eq-nucleo-interno).

#figure(
  image("../figuras/uml_reparto.svg", width: 94%),
  caption: [Diagrama de clases de los criterios de reparto y de las medidas de estabilidad y equidad.],
) <fig-uml-reparto>

Por último, la @fig-uml-estados representa el ciclo de vida de un foco, que gestiona su artefacto `Tarea`. En ella, $tau$ es el instante actual y `dl` el plazo del foco. Llegar justo en el plazo es válido, por lo que `caducar` solo cierra el foco cuando $tau$ lo supera. `anularAsignacion` la invoca la zona cuando se avería algún miembro de la coalición. Las transiciones de `atender` con una coalición no factible son una comprobación de seguridad: no llegan a ocurrir, porque toda coalición asignada es factible y solo se atiende el foco si está completa.

#figure(
  image("../figuras/uml_estados_tarea.svg", width: 94%),
  caption: [Diagrama de estados de `Tarea`.],
) <fig-uml-estados>

== Diagramas INGENIAS

La vista de organización está en el Capítulo IV (@fig-organizacion). Aquí se recogen las otras cuatro y se detallan dos de ellas.

#figure(
  image("../figuras/ingenias_agentes.png", width: 100%),
  caption: [Vista de agentes: objetivos, roles, estado mental y tareas de cada tipo de agente.],
) <fig-agentes>

En la @fig-agentes, cada unidad persigue resolver los focos que se le asignan y es responsable de desplazarse, atender el foco y, en la variante descentralizada, negociar la coalición. El coordinador persigue maximizar $V(CS)$ y es responsable de ejecutar el CSG, crear los grupos y solicitar el reparto.

#figure(
  image("../figuras/ingenias_entorno.svg", width: 86%),
  caption: [Vista de entorno: artefactos percibidos y utilizados por cada agente.],
) <fig-entorno>

En la @fig-entorno, todos los agentes perciben la zona y los focos. El coordinador, o el iniciador en la variante descentralizada, reserva cada tarea para su coalición con `asignar`. Las unidades usan `atender` sobre la tarea. La calculadora la usa el coordinador en la variante centralizada; en la descentralizada, una de las unidades libres registra en ella la situación de la ronda y `lanzador` solicita el reparto. El recolector lo usan todos los agentes.

#figure(
  image("../figuras/ingenias_objetivos.svg", width: 80%),
  caption: [Vista de objetivos y tareas: descomposición del objetivo global y tareas que satisfacen cada subobjetivo.],
) <fig-objetivos>

La @fig-objetivos descompone el objetivo global, maximizar $V(CS)$, en resolver cada foco y repartir su valor de forma estable. Resolver un foco requiere formar la coalición, cubrir los requisitos y llegar a tiempo, lo que corresponde a las condiciones (1) y (2) de factibilidad. Repartir de forma estable corresponde a que la imputación pertenezca al núcleo.

#figure(
  image("../figuras/ingenias_interacciones.svg", width: 82%),
  caption: [Vista de interacciones: iniciador y colaboradores de cada protocolo de formación.],
) <fig-interacciones>

La @fig-interacciones recoge las dos interacciones de formación. En la centralizada, el coordinador dirige la formación y los especialistas colaboran, aunque el primer mensaje lo envía cada unidad libre para comunicar que lo está (@fig-ingenias-formacion). En la descentralizada inicia la unidad libre más cercana al foco que aporta alguna capacidad requerida, y participan las demás unidades libres. El líder se decide después, entre los miembros de la coalición formada.

La @fig-ingenias-tareas amplía la vista de objetivos y tareas con el flujo de una ronda en la variante centralizada: qué consume y produce cada tarea, qué agente es responsable y qué artefacto usa. En la descentralizada, `negociar_coalicion` sustituye a las dos primeras tareas y es responsabilidad de las unidades, mientras que del reparto se encarga `lanzador`. Se omite el `Recolector`, que usan todos los agentes.

#figure(
  image("../figuras/ingenias_tareas.svg", width: 90%),
  caption: [Flujo de tareas de una ronda en la variante centralizada.],
) <fig-ingenias-tareas>

La @fig-ingenias-formacion descompone la interacción `FormacionCentralizada` en sus unidades de interacción, numeradas en el orden en que ocurren. La primera la inicia cada unidad libre. La segunda y la tercera se repiten por cada coalición formada, y la cuarta se dirige a las unidades que quedan sin foco. La interacción descentralizada se detalla en la @fig-auml-contract-net.

#figure(
  image("../figuras/ingenias_formacion_centralizada.svg", width: 94%),
  caption: [Unidades de interacción de `FormacionCentralizada`.],
) <fig-ingenias-formacion>

== Diagramas AUML

La @fig-auml-contract-net muestra la negociación de un foco `T` en la variante descentralizada. El iniciador y los participantes son unidades libres de la ronda `R`, y $n$ es el número de unidades libres sin contar al iniciador. El iniciador también responde a su propio anuncio y puede elegirse a sí mismo, pero esos mensajes no se envían y no aparecen en el diagrama. Una misma unidad puede ser a la vez iniciadora de un foco y participante en otros.

#figure(
  image("../figuras/auml_contract_net.svg", width: 100%),
  caption: [Diagrama de protocolo AUML del Contract Net adaptado a coaliciones. A la derecha, el número de mensajes de cada tipo.],
) <fig-auml-contract-net>
