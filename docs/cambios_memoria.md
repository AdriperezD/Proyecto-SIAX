# Cambios pendientes en la memoria

La memoria se actualiza de una vez al final del proyecto. Aquí se anota cada diferencia entre el código y `docs/memoria/` en cuanto aparece, y se marca al trasladarla.

## Capítulo 2: fundamentación

- [x] **Pagos negativos de Shapley** (_Reparto del valor_). Se exige `x_i >= 0`, pero el valor de Shapley del juego interno puede ser negativo si un subgrupo tiene una alternativa que vale más que `w_t`. El código mantiene la fórmula.
- [x] **Propiedad 2** (_Medida de la estabilidad_). Supone pagos no negativos. Hay que añadir que una unidad con pago negativo se bloquea sola, porque `v({i}) >= 0`, y que en ese caso el incentivo máximo calculado es una cota inferior.
- [x] **Unidades con incentivo** (_Medida de la estabilidad_). Precisar que se cuentan las que pertenecen a alguna coalición _minimal_ bloqueante, no a cualquier grupo bloqueante.
- [x] **Existencia de un reparto estable** (_Medida de la estabilidad_). Añadir la métrica y cómo se calcula: el núcleo de una solución de valor `V` no está vacío si y solo si el mínimo pago total que satisface a todas las coaliciones minimales es `V`.
- [x] **Índice de Gini** (_Medida de la estabilidad_). Precisar que se calcula dentro de cada coalición y que se excluyen, contándolas aparte, las que tienen algún pago negativo.
- [x] **Error de Shapley aproximado** (_Medida de la estabilidad_). Definirlo: media de `|x_i - phi_i|` entre los miembros de la coalición, dividida entre `w_t`.
- [x] **IDP e IP** (_Superaditividad_). Dice que siguen siendo válidos, pero suponen un valor fijo `v(C)` y aquí depende del foco, `v(C, t)`. El profesor pide considerar todos los focos y comparar todas las posibles respuestas, así que cada algoritmo tiene tres versiones:
  - **Focos como jugadores** (`idp`, `ip_anytime`): solo vale más que 0 la unión de un foco con una de sus coaliciones minimales. Así `v(C)` es fijo, el algoritmo no se modifica y se alcanza el óptimo de la ronda.
  - **Foco a foco** (`idp_foco_a_foco`, `ip_anytime_foco_a_foco`): el algoritmo original en cada foco por separado. No se modifica, pero solo es óptimo dentro de cada foco. Obtiene la misma asignación que la voraz, porque todas las coaliciones de un foco valen `w_t`.
  - **Adaptado** (`idp_adaptado`, `ip_anytime_adaptado`): trabaja directamente con `v(C, t)` y alcanza el óptimo de la ronda. IDP rellena una tabla de focos por conjuntos de unidades. IP añade a cada subespacio qué foco atiende la coalición de cada tamaño, como Präntare y Heintz.

## Capítulos 6 y 7: experimentos

- [x] **H1 y H2.** Se contrastan con las versiones adaptadas, elegidas después de ver una prueba piloto; hay que decirlo. Con las originales tampoco se confirman. Los datos son `experimentos/resultados/variantes_u8.csv`, `variantes_u15.csv` y `variantes_u25.csv`, de la versión `c03d5dc`.
- [x] **Soluciones empatadas.** Las estrategias exactas pueden diferir en el valor total: la calidad se compara con el ratio por ronda.

- [x] **H2 e IP adaptado.** Falla porque casi todo el tiempo es preparación (máscaras y ordenación): la primera solución aparece de mediana al 87, 95 y 99 % del tiempo de la ronda con 8, 15 y 25 unidades.
- [x] **IDP adaptado** no es el IDP original: decirlo al contrastar H1. Indicar también cuántas ejecuciones terminan, porque las que faltan son las más difíciles.
- [x] **IP original.** `IpAnytime` prueba también conjuntos de tamaño incorrecto, así que sus tiempos son mayores de lo necesario.
- [x] **25 unidades.** `idp` e `ip_anytime` casi nunca son viables, porque su coste es exponencial en unidades más focos.

## Anexos

- [x] **Anexo A.** El código citado de la exhaustiva y de la voraz es el actual.
- [x] **Anexo D.** Nombres de estrategia de las versiones de IDP e IP.
- [x] **Anexo D.** Los CSV de `eventos/` y `perfiles/`.
- [x] **Anexo B.** Clases de IDP e IP. `uml_modelo.svg` muestra `primeraSolucion: Runnable` y `uml_artefactos.svg`, `registrar(evento)` sin el instante.
- [x] **Anexo C.** Tandas `variantes_*`, de la versión `c03d5dc`.

## Capítulo 4: diseño

Tabla de artefactos (`tab-artefactos`):

- [x] `ZonaCatastrofe`: también publica `unidad(Id, Cap, X, Y, Vel)`. `tiempoViaje` no existe y se ha retirado.
- [x] `averiada(i)` ya está implementada, como dice la memoria. `ZonaCatastrofe` publica además `coalicion_fallida(r, t, averiadas)` cuando se avería algún miembro de la coalición asignada al foco `t` en la ronda `r`. La `Tarea` vuelve entonces a pendiente mediante la operación enlazada `anularAsignacion`.
- [x] `Recolector` y `Configuracion` tienen un parámetro más, `fallos`, que también es una columna del CSV y parte de su nombre (`_p<fallos>`). Afecta al anexo D.
- [x] `Tarea.atender`: falla si algún miembro no ha llegado a la casilla del foco.
- [x] `CalculadoraShapley`: añadir `abrirRonda(r, unidades, focos, tau)`, que guarda la situación al abrirse la ronda `r`; las demás operaciones que dependen de esa situación también reciben `r`, porque las rondas pueden solaparse. `comprobarNucleo` se llama una vez por ronda con los pagos de todas las coaliciones. Añadir también `calcularGini(pagos)` y `calcularErrorShapley(r, coalicion, foco, pagos)`.
- [x] `ZonaCatastrofe`: también publica `coalicion_asignada(r, t, coalicion)`, que la tarea le comunica al asignarse. En la variante descentralizada las unidades deducen de ella, sin mensajes, qué unidades están libres y qué focos siguen pendientes.
- [x] `Recolector`: lo usan todos los agentes (mensajes) y `lanzador` (focos cerrados y exportación), no solo el coordinador. Afecta también a `fig-entorno`.
- [x] `fig-arquitectura`: quitar `tiempoViaje` y la señal `nuevoFoco` (se publica `foco_activo`) y añadir `lanzador`.

Organización:

- [x] Los dos tipos de grupo son subgrupos de un grupo raíz, `SistemaRescate`, porque Moise solo admite uno. Coincide con `fig-organizacion`.
- [x] Moise no tiene roles abstractos: `especialista` no se puede adoptar porque ningún grupo lo incluye.
- [x] El plazo `dl_t` de las obligaciones se expresa con una norma propia en NPL, `plazo`, que vence cuando se añade `vencido(esquema)`. El atributo `ttf` de Moise se mide en tiempo real, no en tiempo de simulación.
- [x] Cada obligación se activa cuando se ha cumplido el objetivo anterior, así que un incumplimiento señala solo a las unidades que no han completado el objetivo en curso.
- [x] En la variante descentralizada, el grupo y su esquema los crea el iniciador aunque no forme parte de la coalición.
- [x] El plazo lo comunica a Moise quien creó el grupo, cuando percibe que la tarea ha caducado. También registra los incumplimientos y disuelve la coalición: destruye el esquema, espera a que los miembros dejen sus roles y destruye el grupo.
- [x] El grupo se disuelve al cerrarse su foco, sin esperar al reparto, que se hace cuando se han cerrado todos los de la ronda.

- [x] Los identificadores de grupo y esquema llevan la ronda (`coalicion_<foco>_<ronda>`), porque un foco puede tener otra coalición si falla la primera.
- [x] La coalición se disuelve en el momento de la avería, sin esperar al plazo ni a que lleguen los demás, que quedan libres. El incumplimiento se registra entonces. El capítulo 4 dice que normalmente se registra al caducar el foco y que `atender` lo devuelve a pendiente si falta algún miembro: eso ya no llega a ocurrir.
- [x] La norma `plazo` usa `vencido(esquema, agente)` en lugar de `vencido(esquema)`, para que una avería no haga incumplir a los compañeros que siguen de camino. Afecta al código citado en el capítulo 5.

Variante descentralizada (_Interacciones_):

- [x] Una unidad aceptada para varios focos no confirma el primero que llega, sino el de más valor. Así el resultado es reproducible y la negociación siempre termina. Por eso el protocolo avanza por vueltas, en las que cada paso espera a todas las respuestas.
- [x] Las unidades que no pueden aportar nada, o que ya están comprometidas, también responden (`sin_propuesta`). Si no hay coalición posible, el iniciador avisa a todas (`desierto`).
- [x] La propuesta lleva capacidades, posición y velocidad, en lugar de roles e instante de llegada, para usar la misma comprobación de factibilidad que el resto. El iniciador elige entre las coaliciones minimales con el criterio de `voraz`.
- [x] El iniciador puede no formar parte de la coalición. En ese caso lidera su primer miembro.
- [x] El reparto lo solicita `lanzador`, que no interviene en la negociación.
- [x] El tiempo de cómputo registrado es la suma del de todos los iniciadores, sin la espera de los mensajes.

Diseño de la evaluación:

- [x] Añadir a las métricas las rondas en las que existe algún reparto estable.
- [x] Añadir a las métricas las obligaciones incumplidas (`obligaciones_incumplidas`). Sin averías siempre es 0, porque toda coalición asignada llega a tiempo.
- [x] Concretar la heterogeneidad: las unidades especializadas son las mismas que las polivalentes (posición, velocidad y especialidad principal), con capacidad 0 en el resto.

- [x] Tasa de fallo de unidades: probabilidad de que una unidad se averíe en cada viaje. La avería es permanente y su instante es uniforme entre la salida y la llegada. El sorteo depende de la semilla, la unidad y el número de viaje.
- [x] Como las coaliciones son minimales, perder a cualquier miembro impide siempre resolver el foco en ese intento. Ninguna estrategia añade miembros de reserva, así que la robustez depende de que quede plazo y unidades para formar otra coalición.

- [x] **Holgura de los plazos** (_Diseño de la evaluación_). Concretar la presión temporal: es un factor (`holgura`, por defecto 1) que multiplica el margen sorteado entre 5 y 20 instantes, redondeado a un entero de al menos 1. Con la misma semilla solo cambian los plazos.
- [x] **Ratio respecto al óptimo** (_Diseño de la evaluación_). Se mide por ronda: valor de los focos asignados entre el óptimo de esa ronda, aunque la coalición se disuelva después. Se excluyen las rondas con óptimo 0.
- [x] **Óptimo de referencia** (`tab-tecnicas` y número de unidades). La memoria dice que lo da la enumeración exhaustiva, pero no termina en un tiempo razonable en muchas rondas de 25 unidades. Lo calcula `Optimo`, una búsqueda exacta con poda que solo devuelve el valor y no es una estrategia. Los tests comprueban que coincide con la exhaustiva. Si supera un número fijo de estados, la ronda se cuenta en `rondas_sin_optimo`.
- [x] **Tamaño de los mensajes** (métricas). Añadirlo: bytes del contenido del mensaje, sin performativa, emisor ni receptor.
- [x] **Tiempo hasta la primera solución** (métricas). Definirlo: tiempo de búsqueda, sin la enumeración, hasta tener una solución completa que se podría devolver. Solo la exhaustiva e IP tienen alguna antes de terminar; en las demás coincide con el tiempo de búsqueda.
- [x] **Memoria** (métricas). Definirla: bytes que reserva el hilo durante la búsqueda, sin la enumeración. Es una cota superior de la memoria ocupada a la vez, porque incluye lo que se libera antes de terminar. De cada ejecución se guarda el máximo entre sus búsquedas. En Contract Net es la de un solo iniciador, no la suma.
- [x] **Perfil _anytime_** (métricas). Implementado. `formar` devuelve una lista de `solucion(Ms, Valor, Cota)` y `exportar` la escribe en `perfiles/<nombre>.csv`. H2 se obtiene de ese fichero: en IP, el último valor de cada formación es el óptimo de la ronda. Se mide de dos formas, en cada ronda y sobre el tiempo total de la ejecución, porque una sola ronda muy larga domina el total. Las calcula `analizar.py --perfiles`, que también dibuja el perfil. Falta añadirlo al anexo D.
- [x] `CalculadoraShapley` (`tab-artefactos`): añadir `calcularOptimo(r)`, que usa `lanzador` al final de la ejecución para no interferir en los tiempos medidos.

- [x] **CSV por evento** (`tab-artefactos`). Lo exige el anexo A.3 del enunciado. `registrar(evento, tau)` recibe también el instante, y `exportar(fichero)` escribe, además de los totales, `eventos/<nombre>.csv`, con una fila por evento y métrica. `ZonaCatastrofe` publica `cierre(t, tau)`, el instante en que se cierra cada foco (su plazo, si caduca).

## Capítulo 5: implementación

Redactado según el código. No quedan huecos `#pendiente` en el propio capítulo. Al completar los del resto de la memoria hay que retirar también la función `pendiente` de `plantilla.typ`:

- [x] Organización en Moise.
- [x] Averías de unidades.
- [x] IDP e IP _anytime_: `Idp`, `IpAnytime` y `JuegoConjunto` (focos como jugadores), `FocoAFoco`, `IdpAdaptado` e `IpAnytimeAdaptado`. `Ronda` reúne los datos que comparten. Las óptimas desempatan como la exhaustiva, restando a cada valor una cantidad que en total no llega a 1, así que exigen valores `w_t` enteros; las de foco a foco, como la voraz. `ip_anytime` recibe además como cota global la suma del valor máximo de cada foco.

- [x] La acción interna `formar` devuelve `computo(Enumeracion, Perfil, Busqueda, Bytes)` en lugar de `tiempos(Enumeracion, Busqueda)`, y `EstrategiaCSG` tiene un segundo método que avisa de cada solución intermedia, no solo de la primera. La medición por repeticiones también se aplica al perfil y a la memoria.
- [x] **Empates completos.** Las estrategias exactas pueden elegir soluciones distintas con el mismo valor, unidades y suma de llegadas. Eso cambia las unidades libres en las rondas siguientes, así que su `valor_total` puede diferir aunque todas alcancen el óptimo en cada ronda.
- [x] Añadir `Optimo` y el registro del tamaño en el plan `enviar`. En `tab-generacion`, el margen de 5 a 20 instantes se multiplica por `holgura`.

## Anexo D: manual

- [x] Añadir el parámetro `holgura`, las columnas `bytes_mensajes`, `ms_primera_solucion`, `bytes_busqueda_maximo`, `rondas_con_optimo`, `rondas_sin_optimo` y `suma_ratio_optimo`, y el sufijo `_h<holgura>` del nombre del CSV. Las columnas `suma_*` ya no son todas por reparto.
- [x] Añadir la columna `valor_focos`, con la que se obtiene el porcentaje del valor conseguido, y el script `experimentos/analizar.py`, con las pruebas estadísticas que aplica.
- [x] Explicar el CSV por evento de `resultados/eventos/` y sus columnas.

## Capítulos 7 y 8: resultados y discusión

- [x] **H3 no se reescribe**: los experimentos no la confirman y se explica en los capítulos 7 a 9 y el anexo C.
