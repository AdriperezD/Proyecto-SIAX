#import "../plantilla.typ": *

= Diseño conceptual de la solución <cap-diseno>

Este capítulo describe cómo se resuelve el problema planteado en el Capítulo I usando el modelo del Capítulo II. Primero se presenta una visión general del funcionamiento y la arquitectura, y después se detallan sus componentes: agentes, entorno, organización y protocolos de interacción. A continuación se recogen los modelos INGENIAS, la justificación de las decisiones de diseño y el diseño de la evaluación.

== Visión general de la solución

El sistema simula la zona de catástrofe y, en cada ronda, ejecuta el siguiente ciclo:

+ La zona abre la ronda y lo notifica a los agentes, porque han aparecido uno o varios focos nuevos o porque se ha liberado alguna unidad y quedan focos pendientes.
+ Se forman las coaliciones para los focos pendientes con las unidades libres. En la variante centralizada lo hace el centro de coordinación ejecutando uno de los algoritmos de CSG; en la descentralizada, las propias unidades mediante Contract Net.
+ Cada coalición se materializa como un grupo Moise: se crea el grupo, cada miembro adopta el rol que se le ha asignado en esa coalición, uno de ellos adopta además el rol de líder y todos se comprometen con las misiones del esquema `atender_foco`, cuyas obligaciones vencen en $dl_t$.
+ Los miembros se desplazan, y el líder invoca la operación `atender` del artefacto del foco, que comprueba la cobertura y el plazo.
+ Se calcula el reparto del valor según el criterio configurado y se comprueba su estabilidad. El recolector registra todas las métricas y el grupo se disuelve.

Las rondas pueden solaparse: mientras unas coaliciones se desplazan, las unidades libres pueden formar otras en una ronda posterior. El tiempo es discreto y avanza cuando todas las unidades han terminado sus acciones en el instante actual. Si en ese instante corresponde abrir una ronda, la zona la abre antes de avanzar y espera a que las unidades terminen de nuevo, de modo que las que se acaban de liberar también participan en ella.

Ambas variantes comparten el entorno, la organización y la comprobación de factibilidad. Así, las diferencias observadas se deben solo a cómo se forman las coaliciones.

== Arquitectura

La @fig-arquitectura muestra la arquitectura en las tres dimensiones de JaCaMo. La dimensión de *agentes* (Jason) contiene la lógica de decisión: qué coaliciones formar, cuándo desplazarse y cómo negociar. La dimensión de *entorno* (CArtAgO) contiene el estado compartido y observable (mapa, focos, métricas) y las operaciones que lo modifican. La dimensión *organizativa* (Moise) fija qué roles existen en una coalición, qué debe hacer cada uno y en qué plazo. Esta separación permite localizar en el código cada elemento del modelo formal: la factibilidad $F^r (C, t)$ se comprueba en el artefacto `Tarea`, la búsqueda de $(CS^r, sigma^r)^*$ se hace en el agente coordinador, el reparto se calcula en `CalculadoraShapley` y la coalición es un grupo Moise.

#figure(
  image("../figuras/arquitectura.svg", width: 100%),
  caption: [Arquitectura del sistema en las tres dimensiones de JaCaMo. Las flechas indican las operaciones con las que los agentes actúan sobre la organización y el entorno.],
) <fig-arquitectura>

Los algoritmos de CSG (exhaustivo, IDP, IP _anytime_, voraz y aleatorio) se implementan en Java como *acciones internas* del agente coordinador, con una interfaz común. Reciben las unidades libres y los focos pendientes y devuelven la estructura, la asignación y, en el caso _anytime_, la secuencia de soluciones intermedias con su instante y su cota. Se ha optado por acciones internas en lugar de artefactos porque decidir la estructura de coaliciones es una responsabilidad del agente coordinador, no un servicio del entorno compartido.

== Agentes

#figure(
  table(
    columns: (0.9fr, 1fr, 1.2fr, 1fr),
    table.header[Agente][Responsabilidad][Comportamiento][Conocimiento],
    [`unidad_rescate` \ (uno por unidad)],
    [Formar parte de coaliciones y ejecutar los focos asignados.],
    [Adopta en cada coalición el rol asignado (uno de los que permite su vector de capacidades) y, si procede, el de líder. Se desplaza al foco y cumple sus misiones. En la variante descentralizada inicia o responde a negociaciones Contract Net.],
    [Su $cap_i$, roles posibles $Rol(i)$, $pos_i$, $vel_i$ y estado (libre, en tránsito, interviniendo, averiada). Percibe los focos activos.],

    [`centro_coordinacion` \ (solo variante centralizada)],
    [Decidir en cada ronda la estructura de coaliciones y la asignación de focos.],
    [Ejecuta el algoritmo de CSG configurado, que decide coaliciones, roles y focos; crea los grupos Moise, comunica las asignaciones y solicita el cálculo del reparto.],
    [Estado de todas las unidades y requisitos, ubicación, plazo y valor de todos los focos pendientes.],
  ),
  caption: [Agentes del sistema.],
) <tab-agentes>

La unidad de rescate es un agente autónomo en ambas variantes: aunque en la centralizada recibe la asignación, es ella la que adopta el rol, se compromete con las misiones y gestiona su desplazamiento. Esto permite, por ejemplo, que una unidad que falla durante el trayecto deje sin cumplir su obligación, lo que la organización detecta como una violación.

== Entorno

#figure(
  table(
    columns: (1fr, 1.4fr, 1.6fr),
    table.header[Artefacto][Propiedades observables y señales][Operaciones],
    [`ZonaCatastrofe` \ (uno)],
    [Dimensiones de la cuadrícula, instante actual $tau$, última ronda abierta `ronda(r, tau)`, número de focos por aparecer, un `foco_activo(t)` por cada foco sin cerrar y un `averiada(i)` por cada unidad averiada.],
    [`tiempoViaje(i, t)`, `moverUnidad(i, destino)`. \ `programarFocos(n)`: sortea en qué instantes aparecen los $n$ focos de la simulación. \ `avanzarTiempo(i)`: indica que la unidad $i$ ha terminado en el instante actual; cuando lo han hecho todas, abre una ronda si corresponde o, si no, avanza el tiempo. \ `cerrarFoco(t, libera)`: la invoca la tarea al resolverse o caducar y retira `foco_activo(t)`; `libera` indica si había una coalición asignada, cuyas unidades quedan libres.],

    [`Tarea` \ (una por foco)],
    [$req_t$, $loc_t$, $dl_t$, $w_t$ y estado (pendiente, asignado, resuelto, caducado).],
    [`asignar(coalicion)`: reserva un foco pendiente para una coalición; falla si ya está asignado o si su plazo ha vencido. \ `atender(coalicion)`: comprueba la cobertura y la llegada en plazo. Si se cumplen, marca el foco como resuelto; si no, lo devuelve a pendiente mientras quede plazo y, si no queda, lo marca como caducado. \ `caducar(tau)`: la invoca la zona al avanzar el tiempo y marca como caducado un foco pendiente o asignado cuyo plazo ha vencido.],

    [`CalculadoraShapley` \ (uno)],
    [—],
    [`repartir(coalicion, foco, criterio, m)`: calcula el reparto igualitario, proporcional, Shapley exacto o Shapley con $m$ permutaciones. \ `comprobarNucleo(x)`: aplica la Propiedad 2.],

    [`Recolector` \ (uno)],
    [Métricas acumuladas de la ejecución.],
    [`registrar(evento)` y `exportar(fichero)`, en formato CSV por ejecución.],
  ),
  caption: [Artefactos CArtAgO del workspace `zona`.],
) <tab-artefactos>

El entorno también es un medio de comunicación indirecta. Los focos se publican como propiedades observables, de modo que todas las unidades los perciben sin necesidad de mensajes. El estado de cada foco es visible para todos y evita que dos coaliciones lo atiendan a la vez.

== Organización

La organización se especifica en Moise y es la que convierte la formación de coaliciones en algo más que una partición de agentes: una coalición es un *grupo* cuyos miembros adoptan *roles* y se comprometen con *misiones* que tienen plazo.

*Especificación estructural.* Hay dos tipos de grupo. `GrupoCoordinacion` solo existe en la variante centralizada y contiene el rol `coordinador`. `Coalicion` se instancia una vez por foco y contiene el rol `lider` (exactamente uno) y los roles de especialidad `sanitario`, `bombero`, `canino`, `excarcelacion` y `dron`, que heredan de un rol abstracto `especialista`. Una unidad adopta un único rol de especialidad por grupo, el que se le ha asignado en la coalición, aunque su vector de capacidades le permita otros; así, la máscara del rol del modelo formal queda impuesta por la organización. La cardinalidad de cada rol de especialidad se fija al crear el grupo según la composición de la coalición. `lider` es compatible con cualquier especialidad, porque el líder es también uno de los especialistas, y tiene autoridad sobre ellos.

*Especificación funcional.* El esquema `atender_foco` descompone el objetivo de resolver el foco en una secuencia de tres misiones: `m_desplazarse` (llegar a $loc_t$), `m_intervenir` (aportar las capacidades) y `m_informar` (invocar `atender` y notificar el resultado).

*Especificación normativa.* Los especialistas están obligados a cumplir `m_desplazarse` y `m_intervenir`, y el líder además `m_informar`. Todas las obligaciones tienen como plazo $dl_t$, de modo que el incumplimiento del plazo del foco aparece en la organización como una violación de norma, que el recolector registra.

== Interacciones

Las unidades *cooperan*, porque todas comparten el objetivo de maximizar el valor de los focos resueltos y, dentro de una coalición, dependen unas de otras para cubrir los requisitos. A la vez *compiten*, porque cada unidad solo puede estar en una coalición y el valor se reparte entre los miembros: si un subgrupo puede ganar más por su cuenta, tiene incentivo para separarse. Este conflicto es el que mide el núcleo. Las dos variantes resuelven la coordinación con protocolos distintos.

*Variante centralizada.* Al abrirse una ronda, cada unidad libre comunica su estado al coordinador (`tell`). El coordinador ejecuta el algoritmo de CSG y, para cada coalición formada, crea el grupo `Coalicion` y envía a cada miembro la orden de adoptar su rol (`achieve`). El número de mensajes por ronda es lineal en el número de unidades libres.

*Variante descentralizada (Contract Net adaptado a coaliciones).* No hay coordinador. Al abrirse una ronda, por cada foco pendiente actúa como iniciador la unidad libre más cercana que aporte alguna capacidad requerida. El protocolo sigue estos pasos:

+ El iniciador anuncia el foco a las demás unidades libres (_call for proposals_) con sus requisitos, ubicación y plazo.
+ Cada unidad que tiene algún rol requerido por el foco responde con una propuesta que incluye los roles que puede ofrecer, con su capacidad en cada uno, y su instante estimado de llegada.
+ El iniciador construye de forma voraz una coalición minimal factible con las propuestas recibidas, eligiendo para cada unidad seleccionada un único rol y priorizando las que más requisito cubren en ese rol y antes llegan.
+ El iniciador acepta a los elegidos, indicando a cada uno su rol, y rechaza al resto. Los aceptados confirman, quedan comprometidos y el iniciador crea el grupo y adopta el rol de líder.

Si varios focos se anuncian a la vez, una unidad sólo puede comprometerse con uno, por lo que puede rechazar una aceptación posterior. En ese caso el iniciador vuelve a anunciar el foco con las unidades restantes. Este protocolo usa solo información local y no garantiza el óptimo, pero no depende de un nodo central. Su coste se mide en número de mensajes.

== Modelos INGENIAS

Los siguientes diagramas describen el sistema con las cinco vistas de la metodología INGENIAS, que relacionan los elementos de las secciones anteriores.

#figure(
  image("../figuras/ingenias_organizacion.png", width: 100%),
  caption: [Vista de organización: grupos, roles con su herencia y cardinalidad, y esquema social perseguido por cada coalición.],
) <fig-organizacion>

La @fig-organizacion representa la organización `SistemaRescate` con sus dos tipos de grupo. Cada `Coalicion_k` se crea y se disuelve dinámicamente y persigue el esquema `atender_foco`. Los roles de especialidad heredan de `especialista`, y cada unidad desempeña en cada coalición uno solo de los roles que permite su vector de capacidades y, en una de ellas por coalición, también el de líder.

#figure(
  image("../figuras/ingenias_agentes.png", width: 100%),
  caption: [Vista de agentes: objetivos, roles, estado mental y tareas de cada tipo de agente.],
) <fig-agentes>

La @fig-agentes muestra que cada unidad persigue resolver los focos que se le asignan y es responsable de desplazarse, atender el foco y, en la variante descentralizada, negociar la coalición. El coordinador persigue maximizar $V(CS)$ y es responsable de ejecutar el CSG, crear los grupos y solicitar el reparto.

#figure(
  image("../figuras/ingenias_entorno.png", width: 86%),
  caption: [Vista de entorno: artefactos percibidos y utilizados por cada agente.],
) <fig-entorno>

En la @fig-entorno, ambos agentes perciben la zona y los focos. Las unidades usan `atender` sobre la tarea y, en la variante descentralizada, también la calculadora y el recolector, que en la centralizada usa el coordinador.

#figure(
  image("../figuras/ingenias_objetivos.png", width: 80%),
  caption: [Vista de objetivos y tareas: descomposición del objetivo global y tareas que satisfacen cada subobjetivo.],
) <fig-objetivos>

La @fig-objetivos descompone el objetivo global, maximizar $V(CS)$, en resolver cada foco y repartir su valor de forma estable. Resolver un foco requiere formar la coalición, cubrir los requisitos y llegar a tiempo, lo que corresponde a las condiciones (1) y (2) de factibilidad. Repartir de forma estable corresponde a que la imputación pertenezca al núcleo.

#figure(
  image("../figuras/ingenias_interacciones.png", width: 82%),
  caption: [Vista de interacciones: iniciador y colaboradores de cada protocolo de formación.],
) <fig-interacciones>

Por último, la @fig-interacciones recoge las dos interacciones de formación. En la centralizada, el coordinador inicia y los especialistas colaboran. En la descentralizada, el líder (iniciador del Contract Net) inicia y los especialistas participan.

== Justificación de las decisiones de diseño

Las técnicas que se comparan vienen fijadas por el enunciado, por lo que lo que hay que justificar no es la elección de una técnica ganadora, sino el diseño de la comparación. La teoría predice que ninguna domina en todos los criterios: los métodos exactos garantizan el óptimo pero no escalan, el _anytime_ y la heurística responden pronto sin garantías completas, y la coordinación descentralizada evita depender de un centro a costa de más mensajes. La @tab-tecnicas resume el papel de cada técnica y la hipótesis que permite contrastar.

#figure(
  table(
    columns: (1fr, 1.15fr, 1.3fr, 1.3fr, 0.65fr),
    table.header[Técnica][Base teórica][Papel en la comparación][Limitación conocida][Hipótesis],
    [Enumeración exhaustiva], [CSG, método exacto], [Óptimo de referencia para el ratio de calidad ($n = 8$).], [Crece con el número de Bell.], [H1],
    [IDP], [CSG, programación dinámica], [Óptimo con muchas menos operaciones.], [Memoria exponencial; no da solución hasta terminar.], [H1],
    [IP _anytime_], [CSG, búsqueda con cotas], [Buena solución pronto, con cota de su distancia al óptimo.], [Peor caso exponencial.], [H2],
    [Voraz], [Heurística], [Respuesta inmediata en instancias grandes.], [Sin garantía; puede bloquear combinaciones mejores.], [—],
    [Contract Net], [Negociación y asignación descentralizada], [Coordinación sin centro, con información local.], [Más mensajes; resultado global no óptimo.], [Centr. vs. descentr.],
    [Aleatorio], [Línea base], [Muestra que el resto aporta algo.], [—], [—],
    [Igualitario, proporcional y Shapley], [Conceptos de solución de juegos cooperativos], [Reparto del valor; estabilidad medida con el núcleo.], [Shapley aproximado pierde sus propiedades exactas y no garantiza estar en el núcleo.], [H3],
  ),
  caption: [Papel de cada técnica en la comparación.],
) <tab-tecnicas>

Además de las técnicas, hay tres decisiones de diseño con base teórica:

- *Búsqueda sobre coaliciones minimales.* La Propiedad 1 garantiza que restringir la búsqueda a coaliciones minimales no pierde el óptimo. Por eso todos los algoritmos se alimentan de la misma lista de coaliciones minimales factibles, lo que reduce drásticamente el espacio y hace la comparación justa.
- *Coaliciones como grupos Moise.* Representar las coaliciones como grupos con roles y misiones permite expresar el plazo del foco como plazo de una obligación y tratar los fallos de unidades como violaciones normativas, algo que una partición de agentes no puede expresar.
- *Separación entre agentes y artefactos.* La decisión reside en los agentes y el estado compartido en los artefactos. Así se respeta la autonomía de los agentes y la comprobación de factibilidad es idéntica en ambas variantes.

El modelo de programación entera de CFSTP @ramchurn2010 se mantiene solo como referencia formal y no se implementa, porque sus autores indican que incluso con 4 agentes y 7 tareas tarda más de dos horas en resolverse.

== Diseño de la evaluación

Los experimentos combinan las siguientes variables independientes:

- número de unidades $n in {8, 15, 25}$ (con 8 el óptimo es calculable);
- número de focos ${5, 15, 30}$;
- heterogeneidad de las capacidades, entre unidades especializadas (un único rol posible) y unidades polivalentes (varios roles posibles);
- presión temporal, es decir, la holgura de los plazos respecto a los tiempos de viaje;
- tasa de fallo de unidades;
- estrategia de formación y criterio de reparto.

El número de focos es el total de la simulación. Aparecen de forma escalonada, en grupos de entre 1 y 3 focos: el primero en el instante 0 y cada uno de los siguientes entre 1 y 5 instantes después del anterior. Estos valores se sortean a partir de la semilla. Este calendario no depende de la estrategia ni del número de unidades, de modo que todas las configuraciones con la misma semilla y el mismo número de focos se enfrentan a los mismos focos en los mismos instantes. El número de rondas, en cambio, es un resultado, porque depende de cuándo se liberan las unidades.

Cada configuración se repite con varias semillas aleatorias. Para cada ejecución se registran el valor total obtenido, el ratio respecto al óptimo, el porcentaje de focos resueltos en plazo, el tiempo de cómputo y la memoria, el tiempo hasta la primera solución válida, el perfil _anytime_ (calidad frente a tiempo), el número de mensajes, la pertenencia al núcleo, el número de unidades con incentivo para desviarse, el incentivo máximo, el índice de Gini del reparto y el error del valor de Shapley aproximado frente al exacto.

Las hipótesis se contrastan así:

- *H1:* con los tiempos y la memoria de IDP frente a la enumeración exhaustiva en las instancias de 8 y 15 unidades.
- *H2:* con el instante en que el perfil _anytime_ supera el 90 % del óptimo.
- *H3:* con la proporción de repartos en el núcleo según el criterio de reparto.
