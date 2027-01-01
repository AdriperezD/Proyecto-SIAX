#import "../plantilla.typ": *

= Diseño de la implementación <cap-implementacion>

Este capítulo describe cómo se ha llevado a código el diseño del Capítulo IV. Primero se presenta la arquitectura y el papel de cada dimensión de JaCaMo; después, los agentes, los mensajes que intercambian y los artefactos que utilizan. Al final se detallan los algoritmos de formación, el reparto del valor y las pruebas, y se resume la correspondencia entre el modelo formal y el código.

== Arquitectura JaCaMo

El sistema está implementado en JaCaMo 1.3.1 y Java 21. La @tab-codigo muestra cómo se reparte el código.

#figure(
  table(
    columns: (1fr, 1.9fr),
    table.header[Ubicación][Contenido],
    [`main.jcm`], [Definición del sistema: el agente `lanzador` y el workspace `zona`.],
    [`src/agt/`], [Agentes Jason.],
    [`src/int/rescate/csg/`], [Algoritmos de formación de coaliciones, expuestos como acción interna de Jason.],
    [`src/org/rescate.xml`], [Especificación de la organización en Moise.],
    [`src/env/rescate/env/`], [Artefactos CArtAgO.],
    [`src/env/rescate/modelo/`], [Modelo del dominio: unidades, focos, coaliciones y comprobación de factibilidad.],
    [`src/env/rescate/reparto/`], [Criterios de reparto y medidas de estabilidad y equidad.],
    [`src/test/`], [Pruebas de la lógica Java y de los agentes.],
  ),
  caption: [Organización del código fuente.],
) <tab-codigo>

El fichero `main.jcm` solo declara el agente `lanzador` y el artefacto `Configuracion`, porque el número de unidades, la variante y el resto de parámetros se conocen al arrancar. `Configuracion` lee y valida esos parámetros y los publica como propiedades observables. A partir de ellos, `lanzador` crea los demás artefactos, programa la aparición de los focos y crea los agentes de la variante correspondiente. Un parámetro no válido detiene la ejecución con un código de error, en lugar de sustituirse por un valor por defecto.

=== Organización

La organización del Capítulo IV se especifica en `rescate.xml`. Al arrancar, `lanzador` la carga en el artefacto `organizacion`, con el que los agentes crean los grupos y los esquemas. En la variante centralizada, el coordinador crea además `GrupoCoordinacion` y adopta en él su rol.

Cada coalición formada se materializa con el plan `crear_coalicion`, que ejecutan el coordinador o el iniciador de Contract Net:

+ Crea el grupo `coalicion_<foco>_<ronda>` y fija la cardinalidad de cada especialidad al número exacto de miembros que la desempeñan. Así, Moise rechaza que una unidad adopte un rol que no corresponde a la composición de la coalición.
+ Crea el esquema `atender_<foco>_<ronda>` y fija el número de comprometidos con las misiones `m_desplazarse` y `m_intervenir` al tamaño de la coalición. Ningún objetivo se puede empezar hasta que se han comprometido todos.
+ Indica al grupo que se haga responsable del esquema cuando esté bien formado, es decir, cuando todos los miembros hayan adoptado su rol y uno de ellos el de líder.

Los nombres llevan la ronda porque un foco puede tener otra coalición si la primera fracasa. El grupo se crea antes de asignar el foco, porque la asignación es visible para las unidades y estas podrían intentar adoptar su rol en un grupo que aún no existe.

*Plazo de las obligaciones.* El atributo `ttf` de Moise se mide en tiempo real, que en este sistema no tiene relación con $dl_t$. Por eso el plazo se expresa con una norma escrita en NPL, el lenguaje normativo de Moise:

#ejemplo[
```
norm plazo:
    committed(A,M,S) & mission_goal(M,G) & well_formed(S) &
    enabled(S,G) & not vencido(S,A) & not done(S,G,A)
    -> obligation(A,true,done(S,G,A),vencido(S,A)).
```
]

Cada agente comprometido con una misión queda obligado a cumplir su objetivo mientras esté habilitado, y la obligación se incumple si antes se añade el hecho `vencido(S,A)`. El hecho incluye al agente para poder señalar a una unidad averiada sin que incumplan sus compañeros.

*Disolución de la coalición.* Tras asignar el foco, quien ha creado el grupo ejecuta en paralelo el plan `supervisar_coalicion`, que realiza la disolución descrita en el Capítulo IV. Para declarar un vencimiento añade `vencido(S,A)` a la organización. Moise emite entonces una señal `oblUnfulfilled` por cada obligación de la norma `plazo` que seguía activa, y el agente la registra en la métrica `obligaciones_incumplidas`. Después destruye el esquema, porque hasta entonces Moise no permite que los miembros dejen sus roles, espera a que los dejen con el plan `abandonar_coalicion` y destruye el grupo. El `lanzador` no exporta las métricas hasta que se han disuelto todas las coaliciones.

=== Agentes Jason

El agente `unidad_rescate` del diseño se implementa con un fichero por variante, `unidad_centralizada.asl` y `unidad_descentralizada.asl`. Ambos incluyen `unidad_comun.asl`, que contiene todo lo que no depende de cómo se forman las coaliciones: entrar en la zona, desplazarse, atender el foco y sincronizarse con el tiempo. Cada variante define únicamente el objetivo `ofrecerse(R)`, es decir, qué hace una unidad libre al abrirse una ronda. De este modo, las diferencias entre variantes quedan aisladas en ese plan.

Otros cinco ficheros agrupan planes compartidos: `contract_net.asl` contiene la negociación, `organizacion.asl` la creación de los grupos y la adopción de roles, `reparto.asl` el reparto del valor de una ronda, que usan `centro_coordinacion` y `lanzador`, `coaliciones.asl` las reglas que indican qué coaliciones siguen vigentes y qué unidades no están disponibles, y `mensajeria.asl` el envío de mensajes. Todos los mensajes pasan por el plan `enviar`, que registra cada uno, con el tamaño de su contenido, antes de enviarlo, por lo que el recuento no depende de que cada plan se acuerde de hacerlo.

Con el parámetro `grabar`, `lanzador` crea además el agente `observador`. Este anota en el artefacto `Grabadora` lo que publica la zona, para reproducir después la ejecución en una página web (Anexo D). No envía mensajes ni toma decisiones, por lo que no influye en el resultado.

=== Artefactos CArtAgO

Los artefactos se crean en el workspace `zona`. `ZonaCatastrofe`, `CalculadoraShapley`, `Recolector` y el artefacto `organizacion` de Moise tienen una única instancia, mientras que la zona crea una `Tarea` por cada foco en el momento en que aparece. La zona y las tareas se comunican mediante operaciones enlazadas (`@LINK`), que solo puede invocar otro artefacto: así, un agente no puede, por ejemplo, declarar caducado un foco.

=== Entorno

La zona es una cuadrícula de $20 times 20$ casillas en la que las unidades y los focos se generan a partir de la semilla de la ejecución, con los rangos de la @tab-generacion. Las unidades, los focos y el calendario de apariciones usan secuencias aleatorias distintas. Por eso los focos y sus instantes de aparición no cambian al variar el número de unidades ni la estrategia. No se garantiza que exista una coalición factible para cada foco.

#figure(
  table(
    columns: (1.6fr, 1.6fr),
    table.header[Dato generado][Valores posibles],
    [Velocidad de la unidad], [1, 2 o 3 casillas por instante],
    [Capacidad en la especialidad principal], [4 o 5],
    [Capacidad en cada una de las demás], [Entre 0 y 2; siempre 0 en las unidades especializadas],
    [Especialidades requeridas por el foco], [2 o 3],
    [Requisito en cada una de ellas], [Entre 1 y 3],
    [Margen entre la aparición y el plazo], [Entre 5 y 20 instantes, multiplicados por `holgura`],
    [Valor $w_t$ del foco], [Entero entre 1 y 10],
    [Focos por aparición], [Entre 1 y 3],
    [Intervalo entre apariciones], [Entre 1 y 5 instantes],
  ),
  caption: [Rangos con los que se generan las unidades y los focos.],
) <tab-generacion>

El tiempo es discreto y lo gobierna la zona. Cada unidad invoca `avanzarTiempo` cuando ha terminado sus acciones en el instante actual, y solo cuando lo han hecho todas se abre una ronda o se pasa al instante siguiente. Esta barrera tiene dos consecuencias. La primera es que el resultado no depende del orden en que la plataforma ejecute los agentes. La segunda es que el tiempo de cómputo de los algoritmos no consume tiempo de simulación: se mide por separado y no hace vencer plazos. Cuando no quedan focos activos ni por aparecer, las unidades dejan de invocar `avanzarTiempo` y el tiempo se detiene mientras se hacen los últimos repartos.

Al pasar de $tau$ a $tau + 1$, la zona cierra primero los focos cuyo plazo ha vencido, después publica las unidades que se averían y disuelve sus coaliciones, mueve las demás unidades en camino y por último publica el nuevo instante. La posición de una unidad que salió en el instante $s$ se obtiene avanzando $floor(vel_i dot (tau - s))$ casillas desde su origen. Como los plazos son enteros, observar la llegada en el primer instante entero posterior no altera si se cumple la @eq-llegada.

La avería se sortea al salir, con la probabilidad `fallos`. Si toca, se elige también al azar en cuál de los instantes del viaje ocurre, y la unidad se queda donde estaba en el instante anterior. Cada sorteo usa un generador propio, creado a partir de la semilla, la unidad y su número de viaje, de modo que el resultado no depende del orden en que salen las unidades.

== Modelo de agentes

=== Creencias

La mayoría de las creencias de los agentes no se escriben en su código, sino que son propiedades observables de los artefactos en los que se enfocan, como `unidad(I, Cap, X, Y, Vel)`, `foco(T, Req, X, Y, Dl, W)` o `estado(T, E)`. Así, el estado compartido tiene una sola fuente. La @tab-creencias recoge las creencias propias.

#figure(
  table(
    columns: (1.05fr, 1.35fr, 1.6fr),
    table.header[Agente][Creencia][Significado],
    [Unidad], [`lider(R, T, C)`], [Lidera la coalición `C`, que atiende `T` desde la ronda `R`.],
    [Unidad], [`ha_llegado(R, T)`], [Está en la casilla del foco `T`.],
    [Unidad], [`cumplido(Objetivo, R, T)`], [Ha cumplido ese objetivo del esquema.],
    [Unidad \ (descentralizada)], [`cfp`, `propuesta_enviada`, `propuesta`, `sin_propuesta`, `seleccion`, `aceptada`, `rechazada`, `desierto`, `confirma`, `renuncia`], [Estado de la negociación de una ronda y una vuelta. Se borran al terminar la ronda.],
    [`centro_coordinacion`], [`libre(I, R)`], [La unidad `I` está libre en la ronda `R`.],
    [Quien crea la coalición], [`incumplida(Normas, Ag, Objetivo)`], [El agente `Ag` no ha cumplido a tiempo ese objetivo.],
    [`lanzador`], [`apertura(R, Tau)`], [La ronda `R` se abrió en el instante `Tau`.],
    [`lanzador`], [`terminada`], [Ya ha empezado el cierre de la ejecución.],
  ),
  caption: [Creencias propias de cada agente.],
) <tab-creencias>

Las condiciones que se consultan con frecuencia se expresan como reglas. Por ejemplo, una unidad está ocupada mientras forme parte de una coalición vigente, es decir, que todavía tiene que atender su foco:

#ejemplo[
```
vigente(R, T, C) :-
    coalicion_asignada(R, T, C) & not coalicion_fallida(R, T, _) & foco_activo(T).
en_curso(R, T, C) :- .my_name(Yo) & vigente(R, T, C) & .member([Yo, _], C).
```
]

No hace falta actualizar esta información al cerrarse un foco o disolverse una coalición. Cuando la zona retira `foco_activo(T)` o publica `coalicion_fallida(R, T, Averiadas)`, la regla deja de cumplirse y la unidad vuelve a estar libre.

=== Objetivos

Los objetivos principales de cada agente son los siguientes:

- *Unidad de rescate*: `entrar_en_zona`, `ofrecerse(R)` al abrirse una ronda, `adoptar_rol(R, T, Rol)` cuando se le asigna un foco, `comprometerse` y `cumplir` por cada obligación que recibe, y `terminar_instante`. En la variante descentralizada, `ofrecerse(R)` incluye `negociar_ronda`, que a su vez se divide en `anunciar`, `responder`, `seleccionar`, `elegir` y `concluir`.
- *Centro de coordinación*: `atender_ronda(R, Tau)`, que se divide en `formar_coaliciones` y `repartir_ronda`. El primero incluye `crear_coalicion` por cada coalición formada.
- *Lanzador*: `leer_configuracion`, `crear_agentes(V)`, `repartir_ronda` en la variante descentralizada y `terminar`.

=== Planes

El plan central del coordinador atiende una ronda completa. Se enfoca en las tareas nuevas, espera a que hayan respondido todas las unidades libres, forma las coaliciones y, cuando concluyen, reparte el valor:

#ejemplo[
```
+!atender_ronda(R, Tau)
    <- for (foco_activo(T) & not estado(T, _)) {
           lookupArtifact(T, Tarea);
           focus(Tarea);
       };
       .wait(not (foco_activo(T) & not estado(T, _)));
       .wait(han_respondido(R, Tau));
       !formar_coaliciones(R, Tau, Asignaciones);
       !repartir_ronda(R, Tau, Asignaciones).
```
]

Como el reparto espera a que concluyan las coaliciones, puede abrirse otra ronda mientras tanto. Jason ejecuta cada una en una intención distinta, de modo que las rondas solapadas no requieren ningún tratamiento especial en el agente.

En las unidades, `adoptar_rol` termina cuando la unidad ha adoptado su rol y observa las obligaciones de su coalición. A partir de ahí no sigue un guion propio, sino que actúa porque la organización la obliga. Primero recibe las obligaciones de comprometerse con sus misiones y después una por cada objetivo, a medida que se habilitan:

#ejemplo[
```
+obligation(Yo, _, committed(Yo, Mision, Esquema), _) : .my_name(Yo)
    <- !comprometerse(Mision, Esquema).

+obligation(Yo, _, done(Esquema, Objetivo, Yo), vencido(Esquema, Yo))
    :  .my_name(Yo) & en_curso(R, T, _)
    <- !cumplir(Objetivo, R, T, Esquema).
```
]

El plan `cumplir` realiza el objetivo y lo comunica a la organización con `goalAchieved`, que habilita el siguiente cuando lo han cumplido todos. Hay un plan `realizar` por objetivo:

- `desplazarse`: la unidad se pone en camino y espera a estar en la casilla del foco.
- `intervenir`: no requiere ninguna acción adicional, porque las capacidades se aportan estando en el foco y es `atender` quien comprueba la cobertura.
- `informar`: solo lo tiene el líder, que invoca `atender` con la coalición.

*Coordinación con el tiempo.* Moise procesa las obligaciones de forma asíncrona, mientras que la simulación avanza por instantes. Para que un foco se atienda en el mismo instante en que llega el último miembro, ninguna unidad de la coalición termina ese instante hasta haber cumplido su último objetivo: `informar` para el líder e `intervenir` para el resto. Así, el retardo de la organización no hace perder instantes de simulación.

*Tratamiento de fallos.* La barrera temporal necesita a todas las unidades, así que un error de programa en una de ellas dejaría la simulación esperando para siempre. Por eso los planes principales tienen un plan de fallo que muestra el error y detiene la ejecución con código de salida 1. De esta forma, una ejecución errónea nunca se confunde con un resultado.

*Averías.* A diferencia de un error de programa, una avería es un suceso del dominio y no detiene la ejecución. La unidad averiada deja de ofrecerse y de moverse, pero su agente sigue terminando los instantes para que el tiempo avance.

La disolución la inicia la zona al avanzar el tiempo, antes de publicar el nuevo instante. Publica `averiada(I)` e invoca `anularAsignacion` en la tarea afectada, que vuelve a `pendiente` e invoca a su vez `liberarCoalicion`. Con ella, la zona cancela los viajes de los demás miembros y publica `coalicion_fallida(R, T, Averiadas)`. Las unidades se consideran libres desde ese momento, así que la ronda siguiente no espera a que los agentes disuelvan el grupo.

=== Eventos

Los agentes reaccionan sobre todo a cambios en las propiedades observables, incluidas las obligaciones que publica Moise. La @tab-eventos recoge los eventos que dirigen la ejecución.

#figure(
  table(
    columns: (1.15fr, 1.1fr, 1.75fr),
    table.header[Evento][Agente][Reacción],
    [`+ronda(R, Tau)`], [Unidad], [Si está libre, se ofrece; si está ocupada o averiada, termina el instante.],
    [`+ronda(R, Tau)`], [`centro_coordinacion`], [Atiende la ronda.],
    [`+ronda(R, Tau)`], [`lanzador` (variante descentralizada)], [Espera a que se formen las coaliciones y solicita el reparto.],
    [`+instante(Tau)`], [Unidad], [Si ha llegado toda su coalición, espera a cumplir su último objetivo; si aún faltan miembros, a cumplir `desplazarse`. Después termina el instante. No reacciona si ya no quedan focos activos ni por aparecer.],
    [`+!adoptar_rol(R, T, Rol)`], [Unidad], [Adopta su rol en el grupo y observa sus obligaciones.],
    [`+obligation(...)`], [Unidad], [Se compromete con la misión o cumple el objetivo que se le exige.],
    [`+sin_foco(R)`], [Unidad (variante centralizada)], [Sigue libre y termina el instante.],
    [`-foco_activo(T)`, `+coalicion_fallida(R, T, _)`], [Unidad], [Si formaba parte de esa coalición, deja sus roles en el grupo.],
    [`-foco_activo(T)`], [`lanzador`], [Si no quedan focos activos ni por aparecer, espera a los últimos repartos y disoluciones, exporta las métricas y termina.],
  ),
  caption: [Eventos que dirigen la ejecución.],
) <tab-eventos>

== Protocolo de comunicación

Los agentes se comunican con las performativas `tell` y `achieve` de Jason. La primera añade una creencia al destinatario y la segunda le delega un objetivo. En la variante descentralizada, los actos del protocolo Contract Net (anuncio, propuesta, aceptación, rechazo y confirmación) se representan en el contenido de mensajes `tell`. La @tab-mensajes los enumera; `K` es la vuelta de la negociación.

#figure(
  table(
    columns: (1.7fr, 1.1fr, 1.5fr),
    table.header[Mensaje][Emisor → receptor][Significado],
    table.cell(colspan: 3)[_Variante centralizada_],
    [`tell libre(I, R)`], [Unidad → centro], [Está libre en la ronda.],
    [`tell lider(R, T, C)`], [Centro → líder], [Lidera la coalición `C`.],
    [`achieve adoptar_rol(R, T, Rol)`], [Centro → miembro], [Debe atender `T` con ese rol.],
    [`tell sin_foco(R)`], [Centro → unidad], [No tiene asignación en esta ronda.],
    table.cell(colspan: 3)[_Variante descentralizada_],
    [`tell cfp(R, K, Foco)`], [Iniciador → libres], [Anuncia el foco.],
    [`tell propuesta(R, K, T, Unidad)`], [Unidad → iniciador], [Ofrece sus capacidades.],
    [`tell sin_propuesta(R, K, T, I)`], [Unidad → iniciador], [No aporta nada o ya está comprometida.],
    [`tell aceptada(R, K, T, Rol)`], [Iniciador → elegida], [La elige con ese rol.],
    [`tell rechazada(R, K, T)`], [Iniciador → no elegida], [No la elige.],
    [`tell desierto(R, K, T)`], [Iniciador → libres], [No hay coalición posible.],
    [`tell confirma(R, K, T, I)`], [Unidad → iniciador], [Se compromete con el foco.],
    [`tell renuncia(R, K, T, I)`], [Unidad → iniciador], [Prefiere otro foco.],
  ),
  caption: [Mensajes de cada variante.],
) <tab-mensajes>

En la variante centralizada, cada unidad libre envía un mensaje y recibe otro, y hay uno más por coalición para nombrar al líder. En la descentralizada, cada anuncio se envía a todas las unidades libres y todas responden, por lo que el número de mensajes crece con el producto de unidades libres y focos, y aumenta con cada vuelta. Los mensajes que un iniciador se dirigiría a sí mismo se resuelven añadiendo la creencia directamente y no se cuentan.

También en la variante centralizada se espera a todas las respuestas antes de decidir. El coordinador sabe cuántas esperar porque percibe qué unidades no están disponibles, bien por formar parte de una coalición vigente o bien por estar averiadas:

#ejemplo[
```
han_respondido(R, _) :-
    unidades(N) & .count(libre(_, R), Libres) &
    .count(no_disponible(_), NoDisponibles) &
    Libres + NoDisponibles == N.
```
]

No se fija un tiempo máximo, porque haría depender el resultado de la carga de la máquina e impediría repetir los experimentos.

=== Relación con el estándar FIPA

La negociación sigue la estructura de `fipa-contract-net` @fipa00029, cuyos actos están definidos en la biblioteca de actos comunicativos de FIPA @fipa00037. La @tab-fipa muestra la correspondencia.

#figure(
  table(
    columns: (1.2fr, 1.2fr, 2fr),
    table.header[Acto FIPA][Mensaje][Diferencia],
    [`cfp`], [`cfp`], [No lleva plazo de respuesta (`reply-by`): se espera a todas.],
    [`propose`], [`propuesta`], [No compromete a la unidad.],
    [`refuse`], [`sin_propuesta`], [Ninguna.],
    [`accept-proposal`], [`aceptada`], [Se aceptan varias propuestas, que forman la coalición.],
    [`reject-proposal`], [`rechazada`, `desierto`], [`desierto` llega a todas las unidades libres, también a las que no han hecho propuesta.],
    [---], [`confirma`, `renuncia`], [Paso añadido.],
    [`inform`, `failure`], [---], [El resultado se observa en el estado de la `Tarea`.],
  ),
  caption: [Correspondencia entre los actos de `fipa-contract-net` y los mensajes de la variante descentralizada.],
) <tab-fipa>

Hay tres diferencias de fondo:

- *Compromiso.* En FIPA la propuesta es vinculante. Aquí una unidad hace propuestas para varios focos a la vez y puede ser aceptada en más de uno, pero solo puede estar en una coalición. Por eso el compromiso se retrasa a un paso posterior, en el que confirma un foco y renuncia a los demás.
- *Vueltas.* En la versión iterada de FIPA @fipa00030, el iniciador repite el anuncio para obtener mejores ofertas. Aquí lo repite porque alguna unidad aceptada ha renunciado y la coalición ha quedado incompleta.
- *Formato.* En FIPA ACL el acto es la performativa y `conversation-id` identifica la conversación @fipa00061. Aquí el acto es el functor del contenido de un `tell`, de modo que cada respuesta queda como una creencia, y la conversación la identifican la ronda, la vuelta y el foco (`R`, `K` y `T`).

A cambio de esperar a todos, el protocolo no tolera que una unidad deje de responder. Las averías no lo bloquean, porque solo ocurren durante un viaje, cuando la unidad no está negociando.

== Artefactos CArtAgO

=== Funciones

La @tab-responsabilidades recoge la responsabilidad de cada artefacto. La lógica que no necesita estado compartido está en clases Java independientes de CArtAgO, como `Factibilidad` o `Estabilidad`. Los artefactos solo traducen los datos y las invocan. Así, la misma comprobación de factibilidad sirve a los algoritmos, a las tareas y a la calculadora, y se puede probar sin arrancar el sistema.

=== Operaciones

La @tab-artefactos enumera las operaciones y las propiedades observables.

// La tabla ocupa más de una página.
#show figure.where(label: <tab-artefactos>): set block(breakable: true)
#figure(
  table(
    columns: (auto, 1.4fr, 2fr),
    table.header[Artefacto][Propiedades observables][Operaciones],
    [`Configuracion`],
    [Una por parámetro (@tab-parametros) y `variante`, o `error_config(M)` si alguno no es válido.],
    [—],

    [`ZonaCatastrofe`],
    [`dimensiones(Ancho, Alto)`, `instante(Tau)`, `ronda(R, Tau)`, `focos_por_aparecer(N)`, `unidad(I, Cap, X, Y, Vel)`, `foco_activo(T)`, `coalicion_asignada(R, T, C)`, `coalicion_fallida(R, T, Averiadas)`, `averiada(I)` y `cierre(T, Tau)`, el instante en que se resuelve o caduca un foco.],
    [`moverUnidad(i, destino)`: pone en camino a la unidad $i$, que puede averiarse durante el viaje; falla si ya está averiada. \ `programarFocos(n)`: sortea en qué instantes aparecen los $n$ focos de la simulación. \ `avanzarTiempo(i)`: indica que la unidad $i$ ha terminado en el instante actual; cuando lo han hecho todas, abre una ronda si corresponde o, si no, avanza el tiempo. \ `cerrarFoco(t, libera)`: la invoca la tarea al resolverse o caducar y retira `foco_activo(t)` y publica `cierre`; `libera` indica si había una coalición asignada, cuyas unidades quedan libres. \ `publicarCoalicion(t, coalicion)`: la invoca la tarea al asignarse y publica `coalicion_asignada`. \ `liberarCoalicion(t)`: la invoca la tarea al volver a estar pendiente; detiene a las unidades de la coalición y publica `coalicion_fallida`. \ `consultarUnidades(ids)`: la invoca la tarea y devuelve el instante actual y el estado de esas unidades.],

    [`Tarea`],
    [`foco(T, Req, X, Y, Dl, W)` y `estado(T, E)`: pendiente, asignado, resuelto o caducado.],
    [`asignar(coalicion)`: reserva un foco pendiente para una coalición; falla si ya está asignado o si su plazo ha vencido. \ `atender(coalicion)`: falla si algún miembro no ha llegado a la casilla del foco; si están todos, comprueba la cobertura y la llegada en plazo. Si se cumplen, marca el foco como resuelto; si no, lo devuelve a pendiente mientras quede plazo y, si no queda, lo marca como caducado. \ `caducar(tau)`: la invoca la zona al avanzar el tiempo y marca como caducado un foco pendiente o asignado cuyo plazo ha vencido. \ `anularAsignacion()`: la invoca la zona cuando se avería un miembro de la coalición y devuelve el foco a pendiente. \ `consultarPendiente(tau)`: la invoca la zona al decidir si abre una ronda e indica si el foco sigue pendiente y le queda plazo.],

    [`CalculadoraShapley`],
    [Ninguna: devuelve sus resultados como parámetros de salida.],
    [`abrirRonda(r, unidades, focos, tau)`: guarda las unidades libres y los focos pendientes al abrirse la ronda $r$. \ `repartir(r, coalicion, foco, criterio, m)`: calcula el reparto igualitario, proporcional, Shapley exacto o Shapley con `m` permutaciones. \ `comprobarNucleo(r, pagos)`: aplica la Propiedad 2 a los pagos de todas las coaliciones de la ronda e indica si existe algún reparto estable. \ `comprobarNucleoInterno(r, coalicion, foco, pagos)`: comprueba la estabilidad interna de una coalición. \ `calcularGini(pagos)` y `calcularErrorShapley(r, coalicion, foco, pagos)`: miden el reparto de una coalición. \ `calcularOptimo(r)`: devuelve el valor óptimo de la ronda $r$. La usa `lanzador` al final de la ejecución, para no interferir en los tiempos medidos.],

    [`Recolector`],
    [Una propiedad por métrica, con su valor acumulado.],
    [`registrar(evento, tau)`: acumula un evento ocurrido en el instante `tau`. \ `exportar(fichero)`: escribe un CSV con los totales de la ejecución, otro con una fila por evento y métrica, y otro con el perfil _anytime_ de cada búsqueda.],

    [`Grabadora` (opcional)],
    [`grabacion(Fase)`: indica si ya están anotados las unidades, los cierres y los datos de los focos.],
    [`anotar(suceso)`: guarda un suceso de la zona; falla si no llega en orden. \ `escribirRepeticion(csv)`: añade la ejecución a la página HTML que reúne las grabadas.],
  ),
  caption: [Propiedades observables y operaciones de los artefactos.],
) <tab-artefactos>

Tres aspectos afectan a la corrección:

- *Exclusión.* CArtAgO ejecuta las operaciones de un artefacto de forma atómica, salvo cuando una de ellas espera a otro artefacto. `asignar` consulta primero a la zona y solo después comprueba que el foco siga pendiente y cambia su estado, sin esperas entre ambos pasos. Por eso un foco no puede quedar asignado a dos coaliciones.
- *Atención de un foco.* `atender` recibe la coalición, exige que cada miembro figure en la asignada con el mismo rol y que esté en la casilla del foco, y evalúa la @eq-cobertura y la @eq-llegada con los datos de la zona, no con los que aporte el agente.
- *Fallo explícito.* Una operación invocada en un estado no válido falla y activa el plan de fallo del agente. No hay correcciones silenciosas.

El ciclo de vida de un foco es *pendiente* → *asignado* → *resuelto*. Un foco pendiente o asignado pasa a *caducado* si vence su plazo, y uno asignado vuelve a pendiente si se avería algún miembro de su coalición. `atender` también lo devolvería a pendiente, o a caducado si no queda plazo, si la coalición no fuera factible, pero eso no llega a ocurrir porque solo se invoca con la coalición completa.

=== Observables

El orden en que se publican las propiedades de la @tab-artefactos forma parte del diseño. La zona retira `foco_activo(T)` o publica `coalicion_fallida(R, T, Averiadas)` antes de anunciar la ronda siguiente, para que ninguna unidad se considere ocupada con una coalición que ya ha concluido, y actualiza `focos_por_aparecer` después de publicar los focos nuevos, para que `lanzador` no dé por terminada la simulación antes de tiempo.

== Algoritmos de formación de coaliciones

Los algoritmos se invocan desde los planes con la acción interna `rescate.csg.formar`, que recibe el nombre de la estrategia, la semilla, las unidades libres, los focos pendientes y el instante. La acción enumera primero las coaliciones minimales factibles de cada foco y después entrega esa lista a la estrategia, que implementa una interfaz común:

#ejemplo[
```java
public interface EstrategiaCSG {
    Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales);

    default Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales,
                                        Progreso progreso) {
        return formar(minimales);
    }

    interface Progreso {
        void mejora(double valor, double cota);
    }
}
```
]

El segundo método permite medir el perfil _anytime_, es decir, cómo mejora la solución con el tiempo. Una estrategia que dispone de soluciones antes de terminar, como la exhaustiva o IP, avisa a `progreso` cada vez que encuentra una mejor, con su valor y con una cota superior del óptimo si la calcula. La primera marca el tiempo hasta la primera solución.

Con esta interfaz, ninguna estrategia puede usar otra noción de factibilidad ni otra lista de coaliciones. El tiempo de enumeración, común a todas, y el de búsqueda se miden por separado. Las primeras ejecuciones de un código en Java son mucho más lentas que las siguientes, porque todavía no se ha compilado, y en instancias pequeñas ese arranque ocultaría la diferencia entre algoritmos. Por eso cada cálculo se repite durante 100 ms, entre 5 y 1000 veces, se descarta la primera mitad de las medidas y se registra la mediana del resto. Si se alcanza un segundo no se repite más. El instante de cada solución intermedia y la memoria se toman en las mismas repeticiones y con la misma mediana.

La acción devuelve la asignación y el término `computo(Enumeracion, Perfil, Busqueda, Bytes)`, que el agente registra en el recolector. `Perfil` es la lista de soluciones encontradas, cada una con su instante, su valor y su cota. La última es la devuelta, y es la única en las estrategias que no tienen ninguna hasta terminar. Si la estrategia no calcula cota, se anota la suma de los valores de los focos atendibles.

*Enumeración de coaliciones minimales.* Se descartan primero las unidades que no llegan a tiempo por sí solas. Es suficiente, porque la coalición llega con su último miembro (@eq-llegada). Con las restantes se cubren una a una las especialidades requeridas, añadiendo unidades hasta alcanzar cada requisito. Un grupo es minimal si, en cada especialidad, retirar al miembro que menos aporta deja el requisito sin cubrir.

*Estrategias.* A partir de esa lista, cada estrategia elige como mucho una coalición por foco sin repetir unidades:

- *Exhaustiva*: recorre en profundidad todas las combinaciones, incluida la opción de dejar un foco sin atender, y conserva la de mayor valor. A igualdad de valor prefiere la que ocupa menos unidades y, después, la de menor suma de tiempos de llegada. Este desempate no cambia el óptimo de la ronda, pero deja más unidades libres para las siguientes. No usa cotas, porque es la referencia sin optimizar de la comparación.
- *Voraz*: recorre los focos de mayor a menor valor y asigna a cada uno la coalición disponible con menos miembros y, a igualdad, la que antes llega.
- *Aleatoria*: recorre los focos en orden aleatorio y elige una coalición disponible al azar. Cada ronda usa una semilla distinta, derivada de la de la ejecución.
- *Contract Net*: cada iniciador invoca la estrategia voraz con un solo foco y las unidades que le han hecho una propuesta.

*IDP e IP.* Cada uno tiene las tres versiones de la @tab-versiones, que comparten la clase `Ronda`. Esta representa cada conjunto de unidades como una máscara de bits e incluye el desempate en los valores: a cada $v(C, t)$ le resta una cantidad que en una solución completa suma menos que 1. Como los valores $w_t$ que se generan son enteros, el desempate nunca cambia qué solución vale más. En las versiones óptimas, esa cantidad reproduce el desempate de la exhaustiva, y en la versión foco a foco, el de la voraz.

- *Focos como jugadores*: la clase `JuegoConjunto` construye la tabla $v$ con los $2^n$ conjuntos de $n$ jugadores, entre unidades y focos, y la entrega al algoritmo original. `Idp` calcula, de menor a mayor, lo máximo que obtiene cada conjunto entero o dividido en dos, y omite las divisiones innecesarias @rahwan2008. `IpAnytime` agrupa las estructuras según los tamaños de sus coaliciones, acota cada grupo y los explora de mayor a menor cota con ramificación y poda @rahwan2009. Recibe además una cota global, la suma del mejor valor de cada foco, con la que puede terminar antes.
- *Foco a foco*: `FocoAFoco` recorre los focos en el orden de la voraz y resuelve cada uno con esos mismos algoritmos y las unidades que siguen libres.
- *IDP adaptado*: en lugar de dividir conjuntos en dos, `IdpAdaptado` añade los focos uno a uno. Si $f_k (S)$ es lo máximo que se obtiene con los $k$ primeros focos y las unidades $S$,
  $ f_k (S) = max(f_(k-1) (S), max_(C subset.eq S) (v(C, t_k) + f_(k-1) (S without C))), quad f_0 (S) = 0, $ <eq-idp-adaptado>
  donde $C$ recorre las coaliciones minimales de $t_k$: o el foco queda sin atender, o lo atiende una de ellas y el resto de unidades se reparte entre los anteriores. La tabla crece con el número de focos y con $2^n$, donde $n$ ya solo cuenta las unidades.
- *IP adaptado*: siguiendo la idea de Präntare y Heintz @prantare2020, cada subespacio de `IpAnytimeAdaptado` fija el tamaño de la coalición que atiende cada foco, o que queda sin atender. Su cota es la suma del máximo de cada foco con ese tamaño, más ajustada que la de IP original porque no mezcla los valores de focos distintos. Los subespacios se exploran de mayor a menor cota y se generan a medida que hacen falta. La búsqueda termina cuando ninguno puede mejorar la mejor solución. No usa ninguna tabla de tamaño $2^n$: guarda las coaliciones minimales y los subespacios pendientes, cuyo número puede crecer exponencialmente con los focos.

Las versiones que usan tablas tienen un tamaño máximo, y la ejecución se detiene con un error si una ronda lo supera: 26 jugadores con el algoritmo original y $2^27$ valores en IDP adaptado. Solo cuentan las unidades que forman parte de alguna coalición minimal y los focos que tienen alguna.

*Soluciones empatadas.* Dos soluciones de una ronda pueden coincidir en valor, número de unidades y suma de llegadas, y cada algoritmo exacto puede devolver una distinta. Todas son óptimas, pero dejan libres unidades diferentes, así que las rondas siguientes y el valor total de la ejecución pueden no coincidir.

*Óptimo de referencia.* La clase `Optimo` calcula el valor máximo de una ronda, sin devolver las coaliciones. Recorre los focos de mayor a menor valor y poda de dos formas: abandona una combinación si ni atendiendo todos los focos restantes superaría a la mejor, y no repite un foco con las mismas unidades ocupadas si ya llegó a él con igual o más valor. Renuncia tras explorar 2 millones de estados, un número y no un tiempo para que las rondas sin óptimo sean las mismas en cualquier máquina.

== Reparto y estabilidad

Los repartos y el núcleo se calculan con la situación que `abrirRonda` guardó al abrirse la ronda, una sola vez y con los pagos de todas sus coaliciones. Si una coalición se disuelve por una avería, el valor de su foco se reparte en la ronda en la que se resuelva, si llega a resolverse.

El valor de Shapley se aplica al juego interno de la coalición. Los subgrupos se representan con máscaras de bits, y cada uno vale lo que el mejor foco que podría resolver por su cuenta (@eq-caracteristica). La versión exacta calcula las contribuciones marginales de todos los subgrupos, y la aproximada promedia las de `m` órdenes elegidos al azar, con una semilla que depende de la ejecución y del foco.

El problema lineal de la @eq-pago-minimo, que determina si existe algún reparto estable, se resuelve con el método símplex revisado sobre su dual. El dual tiene una restricción por unidad, y no una por coalición, por lo que el tamaño de la matriz no depende del número de coaliciones, que puede ser muy grande.

La estabilidad interna (@eq-nucleo-interno) usa el mismo juego interno que el valor de Shapley y, por tanto, el mismo valor para cada subgrupo.

== Pruebas

La implementación se comprueba en dos niveles:

- *Pruebas unitarias* (JUnit 5) de la lógica Java: factibilidad y enumeración, estrategias, óptimo de referencia, medición del cómputo, repartos y estabilidad, generación del escenario, sorteo de averías, ciclo de vida de los focos, configuración y métricas. Varias usan como caso el ejemplo del Capítulo I, cuya solución se conoce.
- *Pruebas de agentes* (JaCaMo), que ejecutan los artefactos y las acciones internas desde agentes Jason: la elección de los participantes y del iniciador en Contract Net, la apertura de rondas, las reglas de la organización, la disolución de las coaliciones, las averías, la asignación y atención de focos, el reparto y la exportación de métricas.

== Correspondencia entre el modelo y el código

La @tab-trazabilidad resume dónde se implementa cada elemento del modelo formal. Los comentarios del código citan las principales ecuaciones y propiedades por su nombre en esta memoria.

#figure(
  table(
    columns: (1.35fr, 1.1fr, 1.6fr),
    table.header[Concepto][Modelo][Implementación],
    [Unidad y roles], [@eq-unidad, @eq-roles], [`Unidad`, `AgenteConRol`],
    [Foco], [@eq-foco], [`Foco`, artefacto `Tarea`],
    [Coalición con un rol por unidad], [@eq-mascara, @eq-coalicion], [`Coalicion`, `AgenteConRol`, grupo Moise `Coalicion`],
    [Factibilidad], [@eq-cobertura, @eq-llegada], [`Factibilidad`, operación `atender`],
    [Coaliciones minimales], [Propiedad 1], [`coalicionesMinimales`, de `Factibilidad`],
    [Un foco por coalición], [@eq-asignacion], [`EstrategiaCSG`, operación `asignar`],
    [Valor de la ronda], [@eq-objetivo], [`Exhaustiva`, `Optimo` y las versiones óptimas de IDP e IP; las demás estrategias lo aproximan],
    [Valor por coalición y foco], [@eq-valor], [`Ronda`, `JuegoConjunto`],
    [Valor de un subgrupo], [@eq-caracteristica], [`JuegoInterno`],
    [Reparto proporcional], [@eq-proporcional], [`Proporcional`],
    [Valor de Shapley], [@eq-shapley], [`ShapleyExacto`, `ShapleyAproximado`],
    [Núcleo], [@eq-core, Propiedad 2], [`Estabilidad`],
    [Estabilidad interna], [@eq-nucleo-interno], [`JuegoInterno`, `Estabilidad`],
    [Existencia de un reparto estable], [@eq-pago-minimo], [`RepartoEstable`],
    [Equidad y error de Shapley], [@eq-gini, @eq-error-shapley], [`Medidas`],
  ),
  caption: [Trazabilidad entre los conceptos, el modelo formal y el código.],
) <tab-trazabilidad>
