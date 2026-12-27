#import "../plantilla.typ": *

// Hueco de una parte sin implementar. No debe quedar ninguno en la versión final.
#let pendiente(cuerpo) = block(
  stroke: (left: 2pt + rojo), inset: (left: 9pt, y: 4pt), width: 100%,
  [*Pendiente.* #cuerpo],
)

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
    [`src/env/rescate/env/`], [Artefactos CArtAgO.],
    [`src/env/rescate/modelo/`], [Modelo del dominio: unidades, focos, coaliciones y comprobación de factibilidad.],
    [`src/env/rescate/reparto/`], [Criterios de reparto y medidas de estabilidad y equidad.],
    [`src/test/`], [Pruebas de la lógica Java y de los agentes.],
  ),
  caption: [Organización del código fuente.],
) <tab-codigo>

El fichero `main.jcm` solo declara el agente `lanzador` y el artefacto `Configuracion`, porque el número de unidades, la variante y el resto de parámetros se conocen al arrancar. `Configuracion` lee y valida esos parámetros y los publica como propiedades observables. A partir de ellos, `lanzador` crea los demás artefactos, programa la aparición de los focos y crea los agentes de la variante correspondiente. Un parámetro no válido detiene la ejecución con un código de error, en lugar de sustituirse por un valor por defecto.

=== Organización

#pendiente[Implementación en Moise de la organización diseñada en el Capítulo IV: grupos, roles, esquema `atender_foco` y normas.]

=== Agentes Jason

El agente `unidad_rescate` del diseño se implementa con un fichero por variante, `unidad_centralizada.asl` y `unidad_descentralizada.asl`. Ambos incluyen `unidad_comun.asl`, que contiene todo lo que no depende de cómo se forman las coaliciones: entrar en la zona, desplazarse, atender el foco y sincronizarse con el tiempo. Cada variante define únicamente el objetivo `ofrecerse(R)`, es decir, qué hace una unidad libre al abrirse una ronda. De este modo, las diferencias entre variantes quedan aisladas en ese plan.

Otros tres ficheros agrupan planes compartidos: `contract_net.asl` contiene la negociación, `reparto.asl` el reparto del valor de una ronda, que usan `centro_coordinacion` y `lanzador`, y `mensajeria.asl` el envío de mensajes. Todos los mensajes pasan por el plan `enviar`, que los registra antes de enviarlos, por lo que el recuento no depende de que cada plan se acuerde de hacerlo.

=== Artefactos CArtAgO

Los artefactos se crean en el workspace `zona`. `ZonaCatastrofe`, `CalculadoraShapley` y `Recolector` tienen una única instancia, mientras que la zona crea una `Tarea` por cada foco en el momento en que aparece. La zona y las tareas se comunican mediante operaciones enlazadas (`@LINK`), que solo puede invocar otro artefacto: así, un agente no puede, por ejemplo, declarar caducado un foco.

=== Entorno

La zona es una cuadrícula de $20 times 20$ casillas en la que las unidades y los focos se generan a partir de la semilla de la ejecución, con los rangos de la @tab-generacion. Las unidades, los focos y el calendario de apariciones usan secuencias aleatorias distintas. Por eso los focos no cambian al variar el número de unidades. Tampoco se garantiza que exista una coalición factible para cada foco.

#figure(
  table(
    columns: (1.6fr, 1.6fr),
    table.header[Dato generado][Valores posibles],
    [Velocidad de la unidad], [1, 2 o 3 casillas por instante],
    [Capacidad en la especialidad principal], [4 o 5],
    [Capacidad en cada una de las demás], [Entre 0 y 2; siempre 0 en las unidades especializadas],
    [Especialidades requeridas por el foco], [2 o 3],
    [Requisito en cada una de ellas], [Entre 1 y 3],
    [Holgura entre la aparición y el plazo], [Entre 5 y 20 instantes],
    [Valor $w_t$ del foco], [Entre 1 y 10],
    [Focos por aparición], [Entre 1 y 3],
    [Intervalo entre apariciones], [Entre 1 y 5 instantes],
  ),
  caption: [Rangos con los que se generan las unidades y los focos.],
) <tab-generacion>

El tiempo es discreto y lo gobierna la zona. Cada unidad invoca `avanzarTiempo` cuando ha terminado sus acciones en el instante actual, y solo cuando lo han hecho todas se abre una ronda o se pasa al instante siguiente. Esta barrera tiene dos consecuencias. La primera es que el resultado no depende del orden en que la plataforma ejecute los agentes. La segunda es que el tiempo de cómputo de los algoritmos no consume tiempo de simulación: se mide por separado y no hace vencer plazos.

Al pasar de $tau$ a $tau + 1$, la zona cierra primero los focos cuyo plazo ha vencido, después mueve las unidades en camino y por último publica el nuevo instante. La posición de una unidad que salió en el instante $s$ se obtiene avanzando $floor(vel_i dot (tau - s))$ casillas desde su origen. Como los plazos son enteros, observar la llegada en el primer instante entero posterior no altera si se cumple la @eq-llegada.

== Modelo de agentes

=== Creencias

La mayoría de las creencias de los agentes no se escriben en su código, sino que son propiedades observables de los artefactos en los que se enfocan, como `unidad(I, Cap, X, Y, Vel)`, `foco(T, Req, X, Y, Dl, W)` o `estado(T, E)`. Así, el estado compartido tiene una sola fuente. La @tab-creencias recoge las creencias propias.

#figure(
  table(
    columns: (1.05fr, 1.35fr, 1.6fr),
    table.header[Agente][Creencia][Significado],
    [Unidad], [`asignada(T)`], [Se le ha asignado el foco `T`.],
    [Unidad], [`lider(T, C)`], [Lidera la coalición `C`, que atiende `T`.],
    [Unidad \ (descentralizada)], [`cfp`, `propuesta`, `sin_propuesta`, `seleccion`, `aceptada`, `rechazada`, `desierto`, `confirma`, `renuncia`], [Estado de la negociación de una ronda y una vuelta. Se borran al terminar la ronda.],
    [`centro_coordinacion`], [`libre(I, R)`], [La unidad `I` está libre en la ronda `R`.],
    [`centro_coordinacion`], [`asignada(I, T)`], [Ha asignado la unidad `I` al foco `T`.],
    [`lanzador`], [`terminada`], [Ya ha empezado el cierre de la ejecución.],
  ),
  caption: [Creencias propias de cada agente.],
) <tab-creencias>

Las condiciones que se consultan con frecuencia se expresan como reglas. Por ejemplo, una unidad está ocupada mientras siga activo un foco que se le haya asignado:

#ejemplo[
```
ocupada :- asignada(T) & foco_activo(T).
```
]

No hace falta actualizar esta información al cerrarse un foco. Cuando la zona retira `foco_activo(T)`, la regla deja de cumplirse y la unidad vuelve a estar libre.

=== Objetivos

Los objetivos principales de cada agente son los siguientes:

- *Unidad de rescate*: `entrar_en_zona`, `ofrecerse(R)` al abrirse una ronda, `adoptar_rol(T, Rol)` cuando se le asigna un foco, `atender_foco` y `terminar_instante`. En la variante descentralizada, `ofrecerse(R)` incluye `negociar_ronda`, que a su vez se divide en `anunciar`, `responder`, `seleccionar`, `elegir` y `concluir`.
- *Centro de coordinación*: `atender_ronda(R, Tau)`, que se divide en `formar_coaliciones` y `repartir_ronda`.
- *Lanzador*: `leer_configuracion`, `crear_agentes(V)`, `repartir_ronda` en la variante descentralizada y `terminar`.

=== Planes

El plan central del coordinador atiende una ronda completa. Se enfoca en las tareas nuevas, espera a que hayan respondido todas las unidades libres, forma las coaliciones y, cuando se cierran sus focos, reparte el valor:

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
       !repartir_ronda(R, Asignaciones).
```
]

Como el reparto espera a que se cierren los focos, puede abrirse otra ronda mientras tanto. Jason ejecuta cada una en una intención distinta, de modo que las rondas solapadas no requieren ningún tratamiento especial en el agente.

En las unidades, el líder atiende el foco en el primer instante en que toda su coalición está en la casilla. El contexto del plan expresa esa condición, y un segundo plan sin contexto cubre el resto de los casos:

#ejemplo[
```
+!atender_foco
    :  lider(T, C) & estado(T, asignado) &
       foco(T, _, X, Y, _, _) & han_llegado(C, X, Y)
    <- lookupArtifact(T, Tarea);
       atender(C)[artifact_id(Tarea)];
       ...
+!atender_foco.
```
]

*Tratamiento de fallos.* La barrera temporal necesita a todas las unidades, así que un error de programa en una de ellas dejaría la simulación esperando para siempre. Por eso los planes principales tienen un plan de fallo que muestra el error y detiene la ejecución con código de salida 1. De esta forma, una ejecución errónea nunca se confunde con un resultado.

#pendiente[Averías de unidades durante el trayecto, que son un suceso del dominio y no un error de programa.]

=== Eventos

Los agentes reaccionan sobre todo a cambios en las propiedades observables. La @tab-eventos recoge los eventos que dirigen la ejecución.

#figure(
  table(
    columns: (1.15fr, 1.1fr, 1.75fr),
    table.header[Evento][Agente][Reacción],
    [`+ronda(R, Tau)`], [Unidad], [Si está libre, se ofrece; si está ocupada, termina el instante.],
    [`+ronda(R, Tau)`], [`centro_coordinacion`], [Atiende la ronda.],
    [`+ronda(R, Tau)`], [`lanzador` (variante descentralizada)], [Espera a que se formen las coaliciones y solicita el reparto.],
    [`+instante(Tau)`], [Unidad], [Atiende el foco si es líder y han llegado todos; después termina el instante.],
    [`+!adoptar_rol(T, Rol)`], [Unidad], [Recibe la asignación, se pone en camino y termina el instante.],
    [`+sin_foco(R)`], [Unidad (variante centralizada)], [Sigue libre y termina el instante.],
    [`-foco_activo(T)`], [`lanzador`], [Si no quedan focos activos ni por aparecer, exporta las métricas y termina.],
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
    [`tell lider(T, C)`], [Centro → líder], [Lidera la coalición `C`.],
    [`achieve adoptar_rol(T, Rol)`], [Centro → miembro], [Debe atender `T` con ese rol.],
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

En ambas variantes se espera a tener todas las respuestas antes de decidir, en lugar de fijar un tiempo máximo. El coordinador sabe cuántas esperar porque cada unidad está libre o asignada a un foco que él mismo le asignó:

#ejemplo[
```
han_respondido(R, _) :-
    unidades(N) & .count(libre(_, R), Libres) &
    .count(asignada(_, T) & foco_activo(T), Ocupadas) &
    Libres + Ocupadas == N.
```
]

Un tiempo máximo haría depender el resultado de la carga de la máquina y, por tanto, impediría repetir los experimentos.

== Artefactos CArtAgO

=== Funciones

Cada artefacto encapsula una responsabilidad:

- `Configuracion` valida y publica los parámetros de la ejecución.
- `ZonaCatastrofe` mantiene el mapa, el tiempo, las rondas y la posición de las unidades, y genera los focos.
- `Tarea` mantiene el ciclo de vida de un foco y decide si una coalición lo resuelve.
- `CalculadoraShapley` calcula los repartos y mide su estabilidad y su equidad.
- `Recolector` acumula las métricas y las exporta.

La lógica que no necesita estado compartido está en clases Java independientes de CArtAgO, como `Factibilidad` o `Estabilidad`. Los artefactos solo traducen los datos y las invocan. Así, la misma comprobación de factibilidad sirve a los algoritmos, a las tareas y a la calculadora, y se puede probar sin arrancar el sistema.

=== Operaciones

La @tab-artefactos enumera las operaciones. Aquí se destacan los aspectos que afectan a la corrección:

- *Exclusión.* CArtAgO ejecuta las operaciones de un artefacto de forma atómica, salvo cuando una de ellas espera a otro artefacto. `asignar` consulta primero a la zona y solo después comprueba que el foco siga pendiente y cambia su estado, sin esperas entre ambos pasos. Por eso un foco no puede quedar asignado a dos coaliciones.
- *Atención de un foco.* `atender` recibe la coalición, exige que cada miembro figure en la asignada con el mismo rol y que esté en la casilla del foco, y evalúa la @eq-cobertura y la @eq-llegada con los datos de la zona, no con los que aporte el agente.
- *Fallo explícito.* Una operación invocada en un estado no válido falla y activa el plan de fallo del agente. No hay correcciones silenciosas.

El ciclo de vida de un foco es *pendiente* → *asignado* → *resuelto*. Un foco pendiente o asignado pasa a *caducado* si vence su plazo, y uno asignado vuelve a pendiente si la coalición que lo atiende no es factible y aún queda plazo.

=== Observables

#figure(
  table(
    columns: (1fr, 1.9fr),
    table.header[Artefacto][Propiedades observables],
    [`Configuracion`], [`estrategia`, `variante`, `reparto`, `permutaciones`, `heterogeneidad`, `semilla`, `unidades` y `focos`, o `error_config(M)` si algún parámetro no es válido.],
    [`ZonaCatastrofe`], [`dimensiones(Ancho, Alto)`, `instante(Tau)`, `ronda(R, Tau)`, `focos_por_aparecer(N)`, `unidad(I, Cap, X, Y, Vel)`, `foco_activo(T)` y `coalicion_asignada(R, T, C)`.],
    [`Tarea`], [`foco(T, Req, X, Y, Dl, W)` y `estado(T, E)`.],
    [`CalculadoraShapley`], [Ninguna: devuelve sus resultados como parámetros de salida.],
    [`Recolector`], [Una propiedad por métrica, con su valor acumulado.],
  ),
  caption: [Propiedades observables de los artefactos.],
) <tab-observables>

El orden en que se publican forma parte del diseño. La zona retira `foco_activo(T)` antes de anunciar la ronda siguiente, para que ninguna unidad se considere ocupada con un foco ya cerrado, y actualiza `focos_por_aparecer` después de publicar los focos nuevos, para que `lanzador` no dé por terminada la simulación antes de tiempo.

== Algoritmos de formación de coaliciones

Los algoritmos se invocan desde los planes con la acción interna `rescate.csg.formar`, que recibe el nombre de la estrategia, la semilla, las unidades libres, los focos pendientes y el instante. La acción enumera primero las coaliciones minimales factibles de cada foco y después entrega esa lista a la estrategia, que implementa una interfaz con un único método:

#ejemplo[
```java
public interface EstrategiaCSG {
    Map<Foco, Coalicion> formar(Map<Foco, List<Coalicion>> minimales);
}
```
]

Con esta interfaz, ninguna estrategia puede usar otra noción de factibilidad ni otra lista de coaliciones. El tiempo de enumeración, común a todas, y el de búsqueda se miden por separado.

*Enumeración de coaliciones minimales.* Se descartan primero las unidades que no llegan a tiempo por sí solas. Es suficiente, porque la coalición llega con su último miembro (@eq-llegada). Con las restantes se cubren una a una las especialidades requeridas, añadiendo unidades hasta alcanzar cada requisito. Un grupo es minimal si, en cada especialidad, retirar al miembro que menos aporta deja el requisito sin cubrir.

*Estrategias.* A partir de esa lista, cada estrategia elige como mucho una coalición por foco sin repetir unidades:

- *Exhaustiva*: recorre en profundidad todas las combinaciones, incluida la opción de dejar un foco sin atender, y conserva la de mayor valor. No usa cotas, porque es la referencia sin optimizar de la comparación. Los conjuntos de unidades se representan con mapas de bits para que comprobar si dos coaliciones son disjuntas sea inmediato.
- *Voraz*: recorre los focos de mayor a menor valor y asigna a cada uno la coalición disponible con menos miembros y, a igualdad, la que antes llega.
- *Aleatoria*: recorre los focos en orden aleatorio y elige una coalición disponible al azar. Cada ronda usa una semilla distinta, derivada de la de la ejecución.
- *Contract Net*: cada iniciador invoca la estrategia voraz con un solo foco y las unidades que le han hecho una propuesta.

#pendiente[Implementación de IDP y de IP _anytime_.]

== Reparto y estabilidad

Al abrirse una ronda, quien forma las coaliciones guarda en `CalculadoraShapley` las unidades libres y los focos pendientes con `abrirRonda`. Cuando se han cerrado todos los focos asignados en ella, se reparte el valor de los resueltos y se comprueba el núcleo una sola vez con todos los pagos.

El valor de Shapley se aplica al juego interno de la coalición. Los subgrupos se representan con máscaras de bits, y cada uno vale lo que el mejor foco que podría resolver por su cuenta (@eq-caracteristica). La versión exacta calcula las contribuciones marginales de todos los subgrupos, y la aproximada promedia las de $m$ órdenes elegidos al azar, con una semilla que depende de la ejecución y del foco.

La pertenencia al núcleo se comprueba recorriendo las coaliciones minimales de la ronda (Propiedad 2). El problema lineal de la @eq-pago-minimo, que determina si existe algún reparto estable, se resuelve con el método símplex revisado sobre su dual. El dual tiene una restricción por unidad, y no una por coalición, por lo que el tamaño de la matriz no depende del número de coaliciones, que puede ser muy grande.

== Pruebas

La implementación se comprueba en dos niveles:

- *Pruebas unitarias* (JUnit 5) de la lógica Java: factibilidad y enumeración, estrategias, repartos y estabilidad, generación del escenario, ciclo de vida de los focos, configuración y métricas. Varias usan como caso el ejemplo del Capítulo I, cuya solución se conoce.
- *Pruebas de agentes* (JaCaMo), que ejecutan los artefactos y las acciones internas desde agentes Jason: la elección de los participantes y del iniciador en Contract Net, la apertura de rondas, la asignación y atención de focos, el reparto y la exportación de métricas.

== Correspondencia entre el modelo y el código

La @tab-trazabilidad resume dónde se implementa cada elemento del modelo formal. Los comentarios del código citan las principales ecuaciones y propiedades por su nombre en esta memoria.

#figure(
  table(
    columns: (1.35fr, 1.1fr, 1.6fr),
    table.header[Concepto][Modelo][Implementación],
    [Unidad y roles], [@eq-unidad, @eq-roles], [`Unidad`, `AgenteConRol`],
    [Foco], [@eq-foco], [`Foco`, artefacto `Tarea`],
    [Coalición con un rol por unidad], [@eq-mascara, @eq-coalicion], [`Coalicion`, `AgenteConRol`],
    [Factibilidad], [@eq-cobertura, @eq-llegada], [`Factibilidad`, operación `atender`],
    [Coaliciones minimales], [Propiedad 1], [`coalicionesMinimales`, de `Factibilidad`],
    [Un foco por coalición], [@eq-asignacion], [`EstrategiaCSG`, operación `asignar`],
    [Valor de la ronda], [@eq-objetivo], [`Exhaustiva`; las demás lo aproximan],
    [Valor de un subgrupo], [@eq-caracteristica], [`JuegoInterno`],
    [Reparto proporcional], [@eq-proporcional], [`Proporcional`],
    [Valor de Shapley], [@eq-shapley], [`ShapleyExacto`, `ShapleyAproximado`],
    [Núcleo], [@eq-core, Propiedad 2], [`Estabilidad`],
    [Existencia de un reparto estable], [@eq-pago-minimo], [`RepartoEstable`],
    [Equidad y error de Shapley], [@eq-gini, @eq-error-shapley], [`Medidas`],
  ),
  caption: [Trazabilidad entre los conceptos, el modelo formal y el código.],
) <tab-trazabilidad>
