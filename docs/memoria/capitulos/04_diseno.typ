#import "../plantilla.typ": *

= Diseño conceptual de la solución <cap-diseno>

== Visión general de la solución

En cada ronda, el sistema ejecuta el siguiente ciclo:

+ La zona abre la ronda y lo notifica a los agentes.
+ Se forman las coaliciones. En la variante centralizada lo hace el centro de coordinación con uno de los algoritmos de CSG; en la descentralizada, las propias unidades mediante Contract Net.
+ Cada coalición se materializa como un grupo Moise, en el que sus miembros adoptan su rol y se comprometen con las misiones del foco.
+ Los miembros se desplazan y el líder atiende el foco, que comprueba la cobertura y el plazo.
+ Cuando han concluido todas las coaliciones de la ronda, se reparte el valor y se comprueba la estabilidad, que depende de los pagos de todas ellas.

Las rondas pueden solaparse: mientras unas coaliciones se desplazan, las unidades libres pueden formar otras en una ronda posterior. Ambas variantes comparten el entorno, la organización y la comprobación de factibilidad, de modo que las diferencias observadas se deben solo a cómo se forman las coaliciones.

== Arquitectura

La @fig-arquitectura muestra el sistema en las tres dimensiones de JaCaMo. Los *agentes* (Jason) deciden, el *entorno* (CArtAgO) mantiene el estado compartido y la *organización* (Moise) fija los roles, las obligaciones y los plazos de cada coalición. Por eso los algoritmos de CSG son *acciones internas* del coordinador y no artefactos: decidir las coaliciones es responsabilidad del agente, no un servicio del entorno.

#figure(
  image("../figuras/arquitectura.svg", width: 88%),
  caption: [Arquitectura del sistema en las tres dimensiones de JaCaMo. Las flechas indican las operaciones con las que los agentes actúan sobre la organización y el entorno.],
) <fig-arquitectura>

== Agentes

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header[][`unidad_rescate` (una por unidad)][`centro_coordinacion` (solo centralizada)],
    [*Responsabilidad*], [Formar parte de coaliciones y atender los focos asignados.], [Formar las coaliciones de cada ronda y solicitar el reparto.],
    [*Objetivo*], [Resolver a tiempo los focos que se le asignan.], [Maximizar el valor de la ronda.],
    [*Capacidades*], [Desplazarse, ejercer uno de sus roles y, si procede, el de líder. En la variante descentralizada, negociar.], [Ejecutar el algoritmo de CSG, crear los grupos y comunicar las asignaciones.],
    [*Información*], [Sus capacidades, posición, velocidad y estado, y los focos activos.], [El estado de todas las unidades y los datos de todos los focos pendientes.],
  ),
  caption: [Agentes del sistema.],
) <tab-agentes>

La unidad es autónoma en ambas variantes: aunque en la centralizada recibe la asignación, es ella la que adopta el rol, se compromete con las misiones y se desplaza. Hay además un agente auxiliar, `lanzador`, que crea los artefactos y los demás agentes, exporta las métricas al terminar y, en la variante descentralizada, solicita el reparto. Opcionalmente, un agente `observador` y un artefacto `Grabadora` registran la ejecución para reproducirla después en una página web (@anexo-manual); son una ayuda visual que no interviene en la simulación ni en los experimentos.

== Entorno

#figure(
  table(
    columns: (1fr, 2.6fr),
    table.header[Artefacto][Responsabilidad],
    [`Configuracion`], [Validar y publicar los parámetros de la ejecución.],
    [`ZonaCatastrofe`], [Mantener el mapa, el tiempo, las rondas y la posición de las unidades, y generar los focos y las averías.],
    [`Tarea` (una por foco)], [Mantener el ciclo de vida del foco y decidir, con `atender`, si una coalición lo resuelve.],
    [`CalculadoraShapley`], [Calcular los repartos y medir su estabilidad y su equidad.],
    [`Recolector`], [Acumular las métricas de la ejecución y exportarlas en ficheros CSV.],
  ),
  caption: [Artefactos CArtAgO del workspace `zona`.],
) <tab-responsabilidades>

El entorno es también un medio de comunicación indirecta. Los focos, las coaliciones asignadas y las averías son propiedades observables, de modo que cada unidad percibe sin mensajes qué focos quedan pendientes y qué unidades siguen libres. `CalculadoraShapley` guarda la situación de cada ronda al abrirse, porque el valor de Shapley y el núcleo dependen de lo que cada grupo podía conseguir entonces, y al repartir las unidades ya se han desplazado.

== Organización

*Especificación estructural.* Del grupo raíz `SistemaRescate` dependen `GrupoCoordinacion`, que solo existe en la variante centralizada y contiene el rol `coordinador`, y `Coalicion`, que se instancia una vez por coalición. Este contiene un `lider` y los roles `sanitario`, `bombero`, `canino`, `excarcelacion` y `dron`, que heredan del rol abstracto `especialista`. Cada unidad adopta un único rol de especialidad por grupo, así que la organización impone la máscara del rol del modelo formal. El líder es también uno de los especialistas y tiene autoridad sobre ellos.

*Especificación funcional.* El esquema `atender_foco` se divide en tres misiones sucesivas: `m_desplazarse` (llegar a $loc_t$), `m_intervenir` (aportar las capacidades) y `m_informar` (invocar `atender`). Cada una empieza cuando todos han cumplido la anterior, de modo que nadie interviene hasta que ha llegado toda la coalición.

*Especificación normativa.* Los especialistas están obligados a cumplir las dos primeras misiones, y el líder además la tercera, con plazo $dl_t$. No cumplirlo a tiempo es una violación de norma, que señala solo a las unidades que no han completado el objetivo en curso.

*Averías y disolución.* Una unidad puede averiarse mientras se desplaza; se queda donde está y no vuelve a participar. Como las coaliciones son minimales, los demás no pueden cubrir los requisitos sin ella, así que la coalición se disuelve en ese momento, el foco vuelve a estar pendiente y sus compañeros quedan libres para otra ronda. Quien ha creado el grupo lo supervisa hasta que se cierra el foco o se avería algún miembro, registra las obligaciones incumplidas (las de las unidades averiadas o, si el foco ha caducado, las de quienes no han terminado) y lo disuelve sin esperar al reparto.

== Interacciones

Las unidades *cooperan*, porque dependen unas de otras para cubrir los requisitos, y a la vez *compiten*, porque el valor se reparte entre los miembros y un subgrupo que pueda ganar más por su cuenta tiene incentivo para separarse. Este conflicto es el que mide el núcleo.

*Variante centralizada.* Al abrirse una ronda, cada unidad libre comunica su estado al coordinador (`tell`). Este ejecuta el algoritmo de CSG, crea un grupo por coalición y ordena a cada miembro que adopte su rol (`achieve`).

*Variante descentralizada.* Adapta a coaliciones el protocolo Contract Net @smith1980 en la versión de FIPA @fipa00029. El iniciador de cada foco es la unidad libre más cercana que aporte alguna capacidad requerida y, a igual distancia, la de menor identificador, de modo que todas lo deducen sin comunicarse. La negociación avanza por vueltas de cinco pasos (@fig-auml-contract-net):

+ Cada iniciador anuncia su foco a las demás unidades libres.
+ Todas responden: con una propuesta, que incluye sus capacidades, posición y velocidad, si tienen algún rol requerido y no están comprometidas, o indicando que no la hacen.
+ El iniciador elige, entre las coaliciones minimales factibles que permiten las propuestas, la de menos miembros y, a igualdad, la que antes llega. Acepta a sus miembros, indicando su rol, y rechaza al resto. Si no hay ninguna, declara el foco desierto en esa ronda.
+ Cada unidad aceptada confirma un solo foco, el de más valor, y renuncia a los demás.
+ Si confirman todos los miembros, el iniciador crea el grupo y le asigna el foco. Si no, vuelve a anunciarlo en la vuelta siguiente, en la que solo hacen propuestas las unidades sin compromiso.

El iniciador es el líder si forma parte de la coalición; si no, lo es el primer miembro. Cada paso espera a todas las respuestas, por lo que el resultado no depende del orden de los mensajes. La negociación siempre termina, porque en cada vuelta el foco elegido de más valor consigue a todos sus miembros.

El criterio de elección es el de la estrategia voraz, pero cada iniciador decide sin conocer lo que eligen los demás. El protocolo no garantiza el óptimo; a cambio, no depende de un nodo central. Su tiempo de cómputo es la suma del que dedican todos los iniciadores a elegir, sin contar la espera de los mensajes.

== Modelos INGENIAS

El sistema se ha modelado con las cinco vistas de la metodología INGENIAS. La @fig-organizacion muestra la de organización, que es la que recoge cómo se materializan las coaliciones. Las de agentes (@fig-agentes), entorno (@fig-entorno), objetivos y tareas (@fig-objetivos) e interacciones (@fig-interacciones) están en el Anexo B.

#figure(
  image("../figuras/ingenias_organizacion.svg", width: 100%),
  caption: [Vista de organización: grupos, roles con su herencia y cardinalidad, y esquema social del que es responsable cada coalición.],
) <fig-organizacion>

Cada `Coalicion_k` de la @fig-organizacion se crea y se disuelve dinámicamente. Las líneas discontinuas son relaciones de Moise que no forman parte de INGENIAS.

== Justificación de las decisiones de diseño

Las técnicas vienen fijadas por el enunciado, así que lo que hay que justificar es el diseño de la comparación. La teoría predice que ninguna domina en todos los criterios: los métodos exactos garantizan el óptimo pero no escalan, el _anytime_ y la heurística responden pronto sin garantías completas, y la coordinación descentralizada evita depender de un centro a costa de más mensajes. La @tab-tecnicas resume el papel de cada técnica y la hipótesis que permite contrastar.

#figure(
  table(
    columns: (1fr, 1.15fr, 1.3fr, 1.3fr, 0.65fr),
    table.header[Técnica][Base teórica][Papel en la comparación][Limitación conocida][Hipótesis],
    [Enumeración exhaustiva], [CSG, método exacto], [Óptimo de cada ronda por fuerza bruta, como referencia de tiempo.], [El número de combinaciones crece exponencialmente con las unidades y los focos.], [H1],
    [IDP], [CSG, programación dinámica], [Óptimo sin recorrer todas las combinaciones, salvo en la versión foco a foco.], [Memoria exponencial; no da solución hasta terminar.], [H1],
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
- *Tres versiones de IDP y de IP.* Ambos suponen un valor por coalición, $v(C)$, y aquí depende también del foco. En lugar de elegir una sola forma de resolverlo, se comparan las tres del Capítulo II (@tab-versiones). Así se ve cuánto influye la forma de representar el problema. Hay que tener en cuenta que IDP adaptado conserva la idea de la programación dinámica, pero no las divisiones en dos ni la forma de omitirlas que caracterizan a IDP.
- *Coaliciones como grupos Moise.* Representar las coaliciones como grupos con roles y misiones permite expresar el plazo del foco como plazo de una obligación y tratar los fallos de unidades como violaciones normativas, algo que una partición de agentes no puede expresar.

#figure(
  table(
    columns: (1fr, 1.5fr, 1.5fr, 1fr),
    table.header[Versión][Estrategias][Tamaño del problema][Óptimo de la ronda],
    [Focos como jugadores], [`idp`, `ip_anytime`], [Un juego con las unidades y los focos.], [Sí],
    [Foco a foco], [`idp_foco_a_foco`, `ip_anytime_foco_a_foco`], [Un juego por foco, con las unidades libres.], [No],
    [Adaptada], [`idp_adaptado`, `ip_anytime_adaptado`], [Las unidades, con un valor por coalición y foco.], [Sí],
  ),
  caption: [Versiones de IDP y de IP _anytime_.],
) <tab-versiones>

La versión foco a foco obtiene la misma asignación que la voraz. Todas las coaliciones que resuelven un foco valen $w_t$, así que dentro de cada foco solo decide el desempate, que es el mismo. Se incluye para comprobar que la dificultad no está en elegir la coalición de un foco, sino en repartir las unidades entre varios.

El modelo de programación entera de CFSTP @ramchurn2010 se mantiene solo como referencia formal y no se implementa, porque sus autores indican que incluso con 4 agentes y 7 tareas tarda más de dos horas en resolverse.
