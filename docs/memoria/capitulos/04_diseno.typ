#import "../plantilla.typ": *

= Diseño conceptual de la solución <cap-diseno>

Este capítulo describe cómo se resuelve el problema planteado en el Capítulo I usando el modelo del Capítulo II. Primero se presenta una visión general del funcionamiento y la arquitectura, y después se detallan sus componentes: agentes, entorno, organización y protocolos de interacción. A continuación se recogen los modelos INGENIAS, la justificación de las decisiones de diseño y el diseño de la evaluación.

== Visión general de la solución

El sistema simula la zona de catástrofe y, en cada ronda, ejecuta el siguiente ciclo:

+ La zona abre la ronda y lo notifica a los agentes, porque han aparecido uno o varios focos nuevos o porque se ha liberado alguna unidad y quedan focos pendientes.
+ Se forman las coaliciones para los focos pendientes con las unidades libres. En la variante centralizada lo hace el centro de coordinación ejecutando uno de los algoritmos de CSG; en la descentralizada, las propias unidades mediante Contract Net.
+ Cada coalición se materializa como un grupo Moise: se crea el grupo, cada miembro adopta el rol que se le ha asignado en esa coalición, uno de ellos adopta además el rol de líder y todos se comprometen con las misiones del esquema `atender_foco`, cuyas obligaciones vencen en $dl_t$.
+ Los miembros se desplazan, y el líder invoca la operación `atender` del artefacto del foco, que comprueba la cobertura y el plazo.
+ Se calcula el reparto del valor según el criterio configurado y se comprueba su estabilidad. Este paso se realiza una vez por ronda, cuando han concluido todas las coaliciones asignadas en ella, porque la estabilidad depende de los pagos de todas las coaliciones. El recolector registra todas las métricas. El grupo de cada coalición se disuelve antes, en cuanto se cierra su foco o se avería algún miembro. En este último caso el foco vuelve a estar pendiente mientras quede plazo.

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
    columns: (1.25fr, 1fr, 1.2fr, 1fr),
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

Además de los agentes del modelo hay un agente auxiliar, `lanzador`, que no participa en la formación de coaliciones. Lee la configuración de la ejecución, crea los artefactos y los demás agentes y, al terminar, exporta las métricas. En la variante descentralizada, en la que no hay coordinador, también solicita el reparto de cada ronda.

== Entorno

// La tabla ocupa más de una página.
#show figure.where(label: <tab-artefactos>): set block(breakable: true)
#figure(
  table(
    columns: (1fr, 1.4fr, 1.6fr),
    table.header[Artefacto][Propiedades observables y señales][Operaciones],
    [`ZonaCatastrofe` \ (uno)],
    [Dimensiones de la cuadrícula, instante actual $tau$, última ronda abierta `ronda(r, tau)`, número de focos por aparecer, un `unidad(i, cap, x, y, vel)` por cada unidad, un `foco_activo(t)` por cada foco sin cerrar, un `coalicion_asignada(r, t, coalicion)` por cada foco asignado en la ronda $r$, un `coalicion_fallida(r, t, averiadas)` si se ha averiado algún miembro de esa coalición y un `averiada(i)` por cada unidad averiada.],
    [`moverUnidad(i, destino)`: pone en camino a la unidad $i$, que puede averiarse durante el viaje; falla si ya está averiada. \ `programarFocos(n)`: sortea en qué instantes aparecen los $n$ focos de la simulación. \ `avanzarTiempo(i)`: indica que la unidad $i$ ha terminado en el instante actual; cuando lo han hecho todas, abre una ronda si corresponde o, si no, avanza el tiempo. \ `cerrarFoco(t, libera)`: la invoca la tarea al resolverse o caducar y retira `foco_activo(t)`; `libera` indica si había una coalición asignada, cuyas unidades quedan libres. \ `publicarCoalicion(t, coalicion)`: la invoca la tarea al asignarse y publica `coalicion_asignada`. \ `liberarCoalicion(t)`: la invoca la tarea al volver a estar pendiente; detiene a las unidades de la coalición y publica `coalicion_fallida`.],

    [`Tarea` \ (una por foco)],
    [$req_t$, $loc_t$, $dl_t$, $w_t$ y estado (pendiente, asignado, resuelto, caducado).],
    [`asignar(coalicion)`: reserva un foco pendiente para una coalición; falla si ya está asignado o si su plazo ha vencido. \ `atender(coalicion)`: falla si algún miembro no ha llegado a la casilla del foco; si están todos, comprueba la cobertura y la llegada en plazo. Si se cumplen, marca el foco como resuelto; si no, lo devuelve a pendiente mientras quede plazo y, si no queda, lo marca como caducado. \ `caducar(tau)`: la invoca la zona al avanzar el tiempo y marca como caducado un foco pendiente o asignado cuyo plazo ha vencido. \ `anularAsignacion()`: la invoca la zona cuando se avería un miembro de la coalición y devuelve el foco a pendiente.],

    [`CalculadoraShapley` \ (uno)],
    [—],
    [`abrirRonda(r, unidades, focos, tau)`: guarda las unidades libres y los focos pendientes al abrirse la ronda $r$. \ `repartir(r, coalicion, foco, criterio, m)`: calcula el reparto igualitario, proporcional, Shapley exacto o Shapley con $m$ permutaciones. \ `comprobarNucleo(r, pagos)`: aplica la Propiedad 2 a los pagos de todas las coaliciones de la ronda e indica si existe algún reparto estable. \ `comprobarNucleoInterno(r, coalicion, foco, pagos)`: comprueba la estabilidad interna de una coalición. \ `calcularGini(pagos)` y `calcularErrorShapley(r, coalicion, foco, pagos)`: miden el reparto de una coalición. \ `calcularOptimo(r)`: devuelve el valor óptimo de la ronda $r$. La usa `lanzador` al final de la ejecución, para no interferir en los tiempos medidos.],

    [`Recolector` \ (uno)],
    [Métricas acumuladas de la ejecución.],
    [`registrar(evento)` y `exportar(fichero)`, en formato CSV por ejecución.],
  ),
  caption: [Artefactos CArtAgO del workspace `zona`.],
) <tab-artefactos>

El entorno también es un medio de comunicación indirecta. Los focos se publican como propiedades observables, de modo que todas las unidades los perciben sin necesidad de mensajes. El estado de cada foco es visible para todos y evita que dos coaliciones lo atiendan a la vez. También lo son las coaliciones asignadas, las que se han disuelto por una avería y las unidades averiadas, de las que las unidades deducen, en la variante descentralizada, cuáles siguen libres y qué focos quedan pendientes.

La calculadora guarda la situación de cada ronda porque tanto el valor de Shapley como el núcleo dependen de lo que cada grupo podía conseguir al abrirse, y cuando se reparte el valor las unidades ya se han desplazado. La identifica por su número porque las rondas pueden solaparse. El recolector lo usan todos los agentes: cada uno registra los mensajes que envía, quien forma las coaliciones registra su tiempo de cómputo y su memoria, quien solicita el reparto registra su estabilidad, quien ha creado un grupo registra sus obligaciones incumplidas y `lanzador` registra los focos cerrados y la calidad de cada ronda y exporta el fichero.

== Organización

La organización se especifica en Moise y es la que convierte la formación de coaliciones en algo más que una partición de agentes: una coalición es un *grupo* cuyos miembros adoptan *roles* y se comprometen con *misiones* que tienen plazo.

*Especificación estructural.* Del grupo raíz `SistemaRescate` dependen dos tipos de grupo. `GrupoCoordinacion` solo existe en la variante centralizada y contiene el rol `coordinador`. `Coalicion` se instancia una vez por cada coalición formada y contiene el rol `lider` (exactamente uno) y los roles de especialidad `sanitario`, `bombero`, `canino`, `excarcelacion` y `dron`, que heredan de un rol abstracto `especialista`. Moise no distingue los roles abstractos, pero `especialista` no se puede adoptar porque ningún grupo lo incluye. Una unidad adopta un único rol de especialidad por grupo, el que se le ha asignado en la coalición, aunque su vector de capacidades le permita otros; así, la máscara del rol del modelo formal queda impuesta por la organización. La cardinalidad de cada rol de especialidad se fija al crear el grupo según la composición de la coalición. El grupo lo crea quien ha formado la coalición: el coordinador o, en la variante descentralizada, el iniciador, aunque no forme parte de ella. `lider` es compatible con cualquier especialidad, porque el líder es también uno de los especialistas, y tiene autoridad sobre ellos.

*Especificación funcional.* El esquema `atender_foco` descompone el objetivo de resolver el foco en una secuencia de tres misiones: `m_desplazarse` (llegar a $loc_t$), `m_intervenir` (aportar las capacidades) y `m_informar` (invocar `atender`, que publica el resultado en el estado del foco). Cada objetivo solo se puede empezar cuando todos los obligados han cumplido el anterior, de modo que nadie interviene hasta que ha llegado toda la coalición.

*Especificación normativa.* Los especialistas están obligados a cumplir `m_desplazarse` y `m_intervenir`, y el líder además `m_informar`. Todas las obligaciones tienen como plazo $dl_t$, de modo que el incumplimiento del plazo del foco aparece en la organización como una violación de norma. El plazo se expresa con una norma propia, porque los que ofrece Moise se miden en tiempo real y no en tiempo de simulación. Como solo es exigible el objetivo en curso, la violación señala a las unidades que no lo han cumplido, y no a toda la coalición. El vencimiento se comunica además por separado para cada agente, de modo que una avería no hace incumplir a los compañeros que siguen de camino.

*Disolución.* Quien ha creado el grupo lo supervisa hasta que se cierra su foco o se avería algún miembro. En el primer caso, si el foco ha caducado, comunica a la organización que ha vencido el plazo de todos los que no han cumplido el objetivo en curso; en el segundo, solo el de las unidades averiadas. Después registra en el recolector cada obligación incumplida y disuelve la coalición, sin esperar al reparto, que se hace cuando han concluido todas las de la ronda. Como toda coalición asignada es factible y llega a tiempo, solo puede haber incumplimientos si se avería alguna unidad.

*Averías.* Una unidad puede averiarse mientras se desplaza. La avería es permanente: la unidad se queda donde está y no vuelve a participar. Como las coaliciones son minimales, los demás miembros no pueden cubrir los requisitos sin ella, así que la coalición se disuelve en ese momento, sin esperar a que lleguen ni a que venza el plazo. El foco vuelve a estar pendiente y los demás se detienen donde están y quedan libres, de modo que se abre una ronda nueva en la que ambos pueden participar si queda plazo.

== Interacciones

Las unidades *cooperan*, porque todas comparten el objetivo de maximizar el valor de los focos resueltos y, dentro de una coalición, dependen unas de otras para cubrir los requisitos. A la vez *compiten*, porque cada unidad solo puede estar en una coalición y el valor se reparte entre los miembros: si un subgrupo puede ganar más por su cuenta, tiene incentivo para separarse. Este conflicto es el que mide el núcleo. Las dos variantes resuelven la coordinación con protocolos distintos.

*Variante centralizada.* Al abrirse una ronda, cada unidad libre comunica su estado al coordinador (`tell`). El coordinador ejecuta el algoritmo de CSG y, para cada coalición formada, crea el grupo `Coalicion` y envía a cada miembro la orden de adoptar su rol (`achieve`). El número de mensajes por ronda es lineal en el número de unidades libres.

*Variante descentralizada (Contract Net adaptado a coaliciones).* Parte del protocolo Contract Net @smith1980 en la versión que estandariza FIPA @fipa00029. No hay coordinador. Al abrirse una ronda, por cada foco pendiente actúa como iniciador la unidad libre más cercana que aporte alguna capacidad requerida. A igual distancia lo es la de menor identificador, de modo que todas las unidades deducen el mismo iniciador sin comunicarse. La negociación avanza por vueltas, y en cada una se siguen estos pasos:

+ Cada iniciador anuncia su foco a las demás unidades libres (_call for proposals_) con sus requisitos, ubicación, plazo y valor.
+ Todas las unidades libres responden. Las que tienen algún rol requerido y no están comprometidas envían una propuesta con sus capacidades, su posición y su velocidad, de las que el iniciador deduce los roles que ofrecen y su instante de llegada. Las demás responden que no hacen propuesta.
+ El iniciador enumera las coaliciones minimales factibles que se pueden formar con las propuestas recibidas y elige la de menos miembros y, a igualdad, la que antes llega. Si no hay ninguna, avisa a todas de que el foco queda desierto en esa ronda.
+ El iniciador acepta a las unidades elegidas, indicando a cada una su rol, y rechaza al resto.
+ Cada unidad aceptada confirma un solo foco, el de más valor entre los que la han elegido, y renuncia a los demás.
+ Si confirman todos los miembros, el iniciador crea el grupo de la coalición y le asigna el foco. Si alguno renuncia, vuelve a anunciar el foco en la vuelta siguiente, en la que solo hacen propuestas las unidades que siguen sin comprometerse.

El iniciador puede no formar parte de la coalición que elige. Si forma parte de ella adopta el rol de líder; si no, lo adopta su primer miembro.

Cada paso espera a todas las respuestas del anterior, y por eso responden también las unidades que no hacen propuesta. Así el resultado no depende del orden en que llegan los mensajes y las ejecuciones son reproducibles. Por el mismo motivo una unidad no confirma el primer foco que la acepta, sino el de más valor. Esta regla garantiza además que la negociación termina: en cada vuelta con algún foco elegido, el de más valor consigue a todos sus miembros, así que al menos un foco queda asignado. La @fig-auml-contract-net recoge el protocolo completo.

El iniciador usa la misma comprobación de factibilidad y el mismo criterio de elección que la estrategia voraz. La diferencia es la información disponible: cada iniciador decide sobre su foco sin conocer lo que eligen los demás. El protocolo no garantiza el óptimo, pero no depende de un nodo central. Su coste se mide en número de mensajes, y su tiempo de cómputo es la suma del que dedican todos los iniciadores a elegir, sin contar la espera de los mensajes.

== Modelos INGENIAS

Los siguientes diagramas describen el sistema con las cinco vistas de la metodología INGENIAS, que relacionan los elementos de las secciones anteriores.

#figure(
  image("../figuras/ingenias_organizacion.svg", width: 100%),
  caption: [Vista de organización: grupos, roles con su herencia y cardinalidad, y esquema social del que es responsable cada coalición.],
) <fig-organizacion>

La @fig-organizacion representa la organización `SistemaRescate` con sus dos tipos de grupo. Cada `Coalicion_k` se crea y se disuelve dinámicamente y es responsable del esquema `atender_foco`. Las líneas discontinuas son relaciones de Moise que no forman parte de INGENIAS. Los roles de especialidad heredan de `especialista`, y cada unidad desempeña en cada coalición uno solo de los roles que permite su vector de capacidades y, en una de ellas por coalición, también el de líder.

#figure(
  image("../figuras/ingenias_agentes.png", width: 100%),
  caption: [Vista de agentes: objetivos, roles, estado mental y tareas de cada tipo de agente.],
) <fig-agentes>

La @fig-agentes muestra que cada unidad persigue resolver los focos que se le asignan y es responsable de desplazarse, atender el foco y, en la variante descentralizada, negociar la coalición. El coordinador persigue maximizar $V(CS)$ y es responsable de ejecutar el CSG, crear los grupos y solicitar el reparto.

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

Por último, la @fig-interacciones recoge las dos interacciones de formación. En la centralizada, el coordinador dirige la formación y los especialistas colaboran, aunque el primer mensaje lo envía cada unidad libre para comunicar que lo está (@fig-ingenias-formacion). En la descentralizada inicia la unidad libre más cercana al foco que aporta alguna capacidad requerida, y participan las demás unidades libres. El líder se decide después, entre los miembros de la coalición formada.

== Justificación de las decisiones de diseño

Las técnicas que se comparan vienen fijadas por el enunciado, por lo que lo que hay que justificar no es la elección de una técnica ganadora, sino el diseño de la comparación. La teoría predice que ninguna domina en todos los criterios: los métodos exactos garantizan el óptimo pero no escalan, el _anytime_ y la heurística responden pronto sin garantías completas, y la coordinación descentralizada evita depender de un centro a costa de más mensajes. La @tab-tecnicas resume el papel de cada técnica y la hipótesis que permite contrastar.

#figure(
  table(
    columns: (1fr, 1.15fr, 1.3fr, 1.3fr, 0.65fr),
    table.header[Técnica][Base teórica][Papel en la comparación][Limitación conocida][Hipótesis],
    [Enumeración exhaustiva], [CSG, método exacto], [Óptimo de cada ronda por fuerza bruta, como referencia de tiempo.], [El número de combinaciones crece exponencialmente con las unidades y los focos.], [H1],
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

- número de unidades $n in {8, 15, 25}$ (la enumeración exhaustiva termina siempre en un tiempo razonable con 8 y con 15; con 25 su tiempo de búsqueda se dispara en muchas rondas);
- número de focos ${5, 15, 30}$;
- heterogeneidad de las capacidades, entre unidades especializadas (un único rol posible) y unidades polivalentes (varios roles posibles). Con la misma semilla, las especializadas son las mismas que las polivalentes, con igual posición, velocidad y especialidad principal, pero con capacidad 0 en el resto;
- presión temporal, mediante la _holgura_: un factor, 1 por defecto, que multiplica el margen entre la aparición de cada foco y su plazo, sorteado entre 5 y 20 instantes. El resultado se redondea a un entero de al menos 1. Con la misma semilla solo cambian los plazos, de modo que las ejecuciones se pueden comparar por pares;
- tasa de fallo de unidades, es decir, la probabilidad de que una unidad se averíe en cada viaje. El instante de la avería es uniforme entre la salida y la llegada;
- estrategia de formación y criterio de reparto.

El número de focos es el total de la simulación. Aparecen de forma escalonada, en grupos de entre 1 y 3 focos: el primero en el instante 0 y cada uno de los siguientes entre 1 y 5 instantes después del anterior. Estos valores se sortean a partir de la semilla. Este calendario no depende de la estrategia ni del número de unidades, de modo que todas las configuraciones con la misma semilla y el mismo número de focos se enfrentan a los mismos focos en los mismos instantes. El número de rondas, en cambio, es un resultado, porque depende de cuándo se liberan las unidades.

El sorteo de las averías depende solo de la semilla, de la unidad y del número de viaje de esa unidad. Con la misma semilla, el primer viaje de una unidad tiene la misma suerte con todas las estrategias, y quien se avería con una tasa también lo hace con cualquiera mayor. Ninguna estrategia añade miembros de reserva, así que la robustez que se mide es la capacidad de formar otra coalición con las unidades y el plazo que quedan.

Cada configuración se repite con al menos 20 semillas aleatorias. Para cada ejecución se registran el valor total obtenido, el ratio respecto al óptimo, el porcentaje de focos resueltos en plazo, el tiempo de cómputo y la memoria, el tiempo hasta la primera solución válida, el perfil _anytime_ (calidad frente a tiempo), el número de mensajes y su tamaño, la pertenencia al núcleo, la existencia de algún reparto estable, la estabilidad interna de cada coalición, el número de unidades con incentivo para desviarse, el incentivo máximo, el índice de Gini del reparto, las obligaciones incumplidas y el error del valor de Shapley aproximado frente al exacto.

Cuatro de estas medidas necesitan una definición precisa:

- *Ratio respecto al óptimo.* Se mide en cada ronda: es el valor de los focos asignados dividido entre el máximo que se podía asignar con las unidades libres y los focos pendientes de ese momento. Cuentan los focos asignados aunque después se averíe una unidad, porque se evalúa la decisión y no la suerte posterior. Se excluyen las rondas en las que ningún foco era atendible. Alcanzar el óptimo en todas las rondas no garantiza el mayor valor total, porque ninguna estrategia conoce los focos futuros. El óptimo no se obtiene con la enumeración exhaustiva, que no termina en muchas rondas de 25 unidades, sino con una búsqueda exacta con poda que solo calcula el valor. No es una de las estrategias comparadas. Si supera un número fijo de estados, la ronda queda sin óptimo y se cuenta aparte.
- *Tiempo hasta la primera solución.* Es el tiempo de búsqueda, sin la enumeración de coaliciones, hasta que la estrategia dispone de una solución completa que podría devolver si se interrumpiera. No dice nada de su calidad. La exhaustiva la tiene en cuanto completa la primera combinación, aunque no puede saber si es la mejor hasta terminar. La voraz y la aleatoria construyen una única solución, así que en ellas coincide con el tiempo total.
- *Memoria.* Son los bytes que reserva el hilo que ejecuta la búsqueda, también sin la enumeración. Incluye lo que se libera antes de terminar, por lo que es una cota superior de la memoria ocupada a la vez. A cambio, no depende del recolector de basura de Java ni de los demás agentes. De cada ejecución se guarda la búsqueda que más reserva. En Contract Net es la de un solo iniciador.
- *Tamaño de los mensajes.* Son los bytes del contenido, sin la performativa, el emisor ni el receptor.

#pendiente[Perfil _anytime_: está definido, pero no se registra todavía, porque depende de la implementación de IP.]

Las hipótesis se contrastan así:

- *H1:* con los tiempos y la memoria de IDP frente a la enumeración exhaustiva en las instancias de 8, 15 y 25 unidades. Con 25, solo en las que la enumeración termina dentro del límite de tiempo.
- *H2:* con el instante en que el perfil _anytime_ supera el 90 % del óptimo.
- *H3:* con la proporción de rondas cuyo reparto está en el núcleo y con el número de unidades con incentivo para desviarse, según el criterio de reparto. La proporción se da también respecto a las rondas en las que existe algún reparto estable, porque en las demás ningún criterio puede estar en el núcleo. Se mide sin averías: los miembros de una coalición que falla no cobran, y la inestabilidad que eso provoca no se debe al criterio.
