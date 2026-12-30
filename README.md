# Coaliciones de Rescate

Una simulación de un escenario de emergencia en el que múltiples focos aparecen conforme avanza el tiempo y las unidades deben coordinarse para formar coaliciones y desplazarse para atenderlos. El sistema está desarrollado bajo el paradigma de la programación orientada a agentes e implementado en JaCaMo. El objetivo principal del sistema es comparar distintas estrategias de formación de coaliciones en una versión centralizada en la que un agente `centro_coordinacion` comanda a los agentes. También se prueba una versión descentralizada utilizando Contract Net para evaluar el rendimiento cuando los agentes deben comunicarse para organizarse. La especificación completa está en la memoria (`docs/memoria/`).

## Requisitos

- Java 21. El resto de dependencias, incluidos Gradle y JaCaMo, las descarga el wrapper (`./gradlew`; en Windows, `gradlew.bat`).

También se puede ejecutar con [Docker](#docker), sin instalar Java.

## Ejecución

```bash
./gradlew run
./gradlew run -Pestrategia=exhaustiva -Psemilla=7 -Punidades=6 -Pfocos=3
```

Todos los parámetros son opcionales porque tienen un valor por defecto y se pasan con `-P<parámetro>=<valor>`:

| Parámetro | Valores aceptados | Por defecto | Descripción |
| --- | --- | --- | --- |
| `estrategia` | `voraz`, `exhaustiva`, `idp`, `idp_foco_a_foco`, `idp_adaptado`, `ip_anytime`, `ip_anytime_foco_a_foco`, `ip_anytime_adaptado`, `aleatoria`, `contract_net` | `voraz` | Algoritmo de formación de coaliciones. |
| `reparto` | `igualitario`, `proporcional`, `shapley`, `shapley_aproximado` | `igualitario` | Criterio con el que cada coalición se reparte el valor de su foco. |
| `permutaciones` | Entero ≥ 1 | `1000` | Órdenes que muestrea `shapley_aproximado`; no afecta al resto. |
| `heterogeneidad` | `polivalentes`, `especializadas` | `polivalentes` | Unidades con varios roles posibles o con uno solo. |
| `semilla` | Cualquier entero de 32 bits | `1` | Determina las unidades, los focos, los instantes en que aparecen, las averías y las elecciones de `aleatoria` y `shapley_aproximado`. |
| `unidades` | Entero ≥ 1 | `8` | Número de unidades de rescate. |
| `focos` | Entero ≥ 1 | `3` | Número total de focos de emergencia, que aparecen de forma escalonada. |
| `fallos` | Número entre 0 y 1 | `0` | Probabilidad de que una unidad se averíe en cada viaje. |
| `holgura` | Número > 0 | `1` | Factor que multiplica el margen entre la aparición de cada foco y su plazo, que se sortea entre 5 y 20 instantes. Con menos de 1 hay más presión temporal. |
| `grabar` | `true`, `false` | `false` | Añade la ejecución a la [repetición visual](#repetición-visual). |

IDP e IP suponen un valor por coalición, `v(C)`, pero aquí depende también del foco, `v(C, t)`. Por eso cada uno tiene tres versiones:

| IDP | IP | Planteamiento | ¿Óptimo de la ronda? |
| --- | --- | --- | --- |
| `idp` | `ip_anytime` | Algoritmo original, con los focos como jugadores de un único juego junto con las unidades. | Sí |
| `idp_foco_a_foco` | `ip_anytime_foco_a_foco` | Algoritmo original en cada foco por separado, de mayor a menor valor. Obtiene la misma asignación que `voraz`. | No |
| `idp_adaptado` | `ip_anytime_adaptado` | Algoritmo adaptado para trabajar con `v(C, t)`. | Sí |

Su tamaño está limitado; si una ronda lo supera, la ejecución se detiene con un error. `idp` e `ip_anytime` admiten 26 elementos entre unidades que pueden atender algún foco y focos atendibles; las versiones foco a foco, 25 unidades por foco; `idp_adaptado`, una tabla de 2^27 valores ((focos − 1) · 2^unidades), e `ip_anytime_adaptado`, 64 unidades.

La ejecución termina sola cuando no queda ningún foco activo ni por aparecer. Las métricas se guardan en `resultados/<estrategia>_<reparto>_<heterogeneidad>_s<semilla>_u<unidades>_f<focos>_m<permutaciones>_p<fallos>_h<holgura>.csv`; repetir una configuración sobrescribe su fichero. Las columnas `suma_*` acumulan un valor por reparto o por ronda. Las medias se obtienen así:

- **Porcentaje del valor conseguido:** `100 * valor_total / valor_focos`, donde `valor_focos` suma el valor de todos los focos, resueltos o no.
- **Ratio respecto al óptimo:** `suma_ratio_optimo / rondas_con_optimo`. En cada ronda compara el valor de los focos asignados con el máximo que se podía asignar con las unidades libres y los focos pendientes de ese momento. No se cuentan las rondas en las que ningún foco era atendible, ni las de `rondas_sin_optimo`, cuyo óptimo exige demasiado cómputo.
- **Tamaño de los mensajes:** `bytes_mensajes / mensajes`. Se cuentan los bytes del contenido, sin la performativa, el emisor ni el receptor.
- **Tiempo hasta la primera solución:** `ms_primera_solucion / rondas`. Es la parte de `ms_busqueda` que pasa hasta que la estrategia tiene una solución completa que podría devolver; para contar desde el inicio de la ronda hay que sumarle `ms_enumeracion`. Solo `exhaustiva` y las tres versiones de `ip_anytime` tienen soluciones antes de terminar; en las demás coincide con `ms_busqueda`.
- **Gini:** `suma_gini / (focos_resueltos - repartos_con_pago_negativo)`, porque el índice no está definido con pagos negativos.
- **Estabilidad interna:** `repartos_en_nucleo_interno / focos_resueltos`, la proporción de repartos en los que ningún subgrupo de la coalición ganaría más por su cuenta.
- **Error de Shapley:** `suma_error_shapley / focos_resueltos`. Solo tiene sentido con `shapley_aproximado`; con los demás criterios vale 0.

`bytes_busqueda_maximo` no es una suma, sino la memoria de la búsqueda que más ha reservado en toda la ejecución. No incluye la enumeración, que es común a todas las estrategias. Cuenta también lo que se libera antes de terminar, así que es una cota superior de la memoria ocupada a la vez.

El ratio mide cada ronda por separado: alcanzar el óptimo en todas no garantiza el mayor `valor_total`. Tampoco depende de las averías, porque cuenta las coaliciones formadas aunque después se disuelvan.

Además, `resultados/eventos/` contiene, con el mismo nombre, un CSV con el detalle de cada ejecución: una fila por evento y métrica, con las columnas `ejecucion_id`, `semilla`, `configuracion`, `tiempo_ciclo`, `agente`, `evento`, `metrica` y `valor`. Las métricas son las mismas que las del CSV de totales, que se obtienen sumando sus filas (o con el máximo, en `bytes_busqueda_maximo` e `incentivo_maximo`). `tiempo_ciclo` es el instante de la simulación: el de cierre en los focos y en las medidas de su reparto, el de apertura en cada ronda y en su óptimo, y el actual en el resto. `agente` es quien registra el evento.

En `resultados/perfiles/`, también con el mismo nombre, está el perfil _anytime_: cómo mejora la solución durante cada búsqueda. Tiene una fila por solución de más valor que la anterior, con los milisegundos que tarda en encontrarse (`ms`), su `valor`, la `cota` (lo máximo que podía valer el óptimo según lo explorado hasta entonces) y la duración total, `ms_busqueda`. `formacion` numera las búsquedas de la ejecución. Las estrategias sin soluciones intermedias tienen una sola fila por búsqueda.

Si algún parámetro no es válido o se produce un error, el programa termina con código de salida 1.

## Repetición visual

```bash
./gradlew run -Pestrategia=ip_anytime_adaptado -Pfocos=5 -Psemilla=30 -Pgrabar=true
```

Con `-Pgrabar=true`, la ejecución se añade además a `resultados/repeticiones.html`, una página que la reproduce paso a paso: el mapa, las coaliciones, las averías y el estado de los focos. Se abre con doble clic en cualquier navegador, sin conexión a internet.

La página reúne todas las ejecuciones grabadas y permite elegir cuál ver: primero el escenario (semilla, unidades, focos, fallos y holgura) y después la estrategia. Al cambiar de estrategia se mantiene el instante, para comparar qué hace cada una en el mismo momento. La barra espaciadora y la flecha derecha avanzan un instante, y la izquierda retrocede. Repetir una configuración sustituye su grabación, y para empezar de cero basta con borrar el fichero. No lances a la vez varias ejecuciones con `-Pgrabar=true`, porque una podría borrar la grabación de otra.

`docs/repeticiones.html` es un ejemplo ya grabado con las diez estrategias en dos escenarios de 8 unidades y 5 focos: sin averías (semilla 30) y con averías (semilla 11, `-Pfallos=0.3`).

Es solo una ayuda visual que no interviene en los experimentos: un agente `observador` anota lo que publica el entorno, sin enviar mensajes ni tomar decisiones, y la tarea `experimentos` no admite este parámetro. No uses ejecuciones grabadas para medir tiempos, porque el observador también consume procesador.

## Docker

En Linux y Mac, `rescate.sh` construye la imagen y ejecuta el proyecto en ella. Solo hace falta tener Docker en marcha:

```bash
./rescate.sh run -Pestrategia=voraz -Psemilla=7
```

Los argumentos son los de `./gradlew`, así que también sirven `experimentos` y `testJaCaMo`. Los CSV quedan en la carpeta `resultados/` del ordenador. La primera vez necesita conexión a internet y tarda varios minutos, porque la imagen incluye Java 21, todas las dependencias y el sistema compilado. Después solo se vuelve a construir si cambia el código.

En Windows (PowerShell) hay que usar los comandos de Docker:

```powershell
docker build -t rescate .
docker run --rm -v "${PWD}/resultados:/app/resultados" rescate run -Pestrategia=voraz -Psemilla=7
```

Los tiempos de cómputo solo son comparables entre ejecuciones hechas en la misma máquina y de la misma forma, siempre con Docker o siempre sin él.

## Experimentos

`experimentos` ejecuta todas las combinaciones de los parámetros y reúne sus métricas en `resultados/experimentos.csv`, con una fila por ejecución. Los parámetros se llaman igual que los de `run`, pero admiten listas y rangos:

```bash
./gradlew experimentos -Pestrategia=voraz,contract_net -Punidades=8,15 -Pfocos=5,15 -Psemilla=1-10
```

Sin parámetros lanza una tanda pequeña: `voraz`, `aleatoria` y `contract_net` con 8 unidades, 5 focos y las semillas 1 a 5. Tiene dos opciones más:

- `-Pparalelo=<n>` (por defecto, 1): ejecuciones a la vez. Con más de una, las columnas `ms_*` no sirven para comparar tiempos, porque las ejecuciones compiten por el procesador.
- `-Plimite=<segundos>` (por defecto, 120): tiempo máximo de cada ejecución, incluido el arranque.

Si alguna falla o supera el límite, el resto continúa, pero la tarea termina con error e indica cuáles han sido. Esas no aparecen en el CSV y su salida queda en `resultados/fallos/`. Cada tanda sustituye a `experimentos.csv`; copia el fichero si quieres conservarlo.

## Análisis

`experimentos/analizar.py` calcula a partir de esos CSV las estadísticas y las figuras de la memoria. Necesita [uv](https://docs.astral.sh/uv/), que descarga Python y las librerías, con versiones fijas, sin instalarlas en el sistema:

```bash
uv run experimentos/analizar.py resultados/experimentos.csv
uv run experimentos/analizar.py h3.csv --comparar reparto --eje heterogeneidad --salida resultados/analisis_h3
uv run experimentos/analizar.py --perfiles resultados/perfiles
```

Los CSV de los experimentos de la memoria están en `experimentos/resultados/`, uno por tanda; el Anexo C de la memoria indica con qué comando se obtuvo cada uno.

Admite varios CSV a la vez y compara las estrategias, o el parámetro que se indique con `--comparar`, en cada configuración de los demás. En `resultados/analisis/` deja:

- `resumen.csv`: número de ejecuciones, media, intervalo de confianza al 95 % (t de Student), desviación típica y mediana de cada métrica.
- `comparaciones.csv`: cada par de estrategias con las semillas que comparten, porque se enfrentan al mismo escenario. Incluye la prueba de Wilcoxon, su valor p corregido con Holm entre los pares de la misma métrica y configuración, y el tamaño del efecto (correlación biserial por rangos: de -1 a 1, positivo si la primera obtiene valores mayores).
- Una figura SVG por métrica, con la media y su intervalo. `--eje` elige el parámetro del eje horizontal.

Con `--perfiles`, que se puede combinar con los CSV de totales, analiza además los perfiles _anytime_ de una carpeta. Usa todos los que contiene, también los de tandas anteriores, pero solo los de las estrategias cuya solución final es el óptimo de la ronda: `exhaustiva`, `idp`, `idp_adaptado`, `ip_anytime` e `ip_anytime_adaptado`. No cuentan las rondas sin focos atendibles. Deja:

- `resumen_perfiles.csv`: las mismas estadísticas para las tres medidas de H2, calculadas en cada ejecución. `porcentaje_rondas_h2` es el porcentaje de rondas que alcanzan el 90 % del óptimo en menos del 5 % de su tiempo de búsqueda; `porcentaje_tiempo_ronda`, la media entre rondas del porcentaje de tiempo que tardan en alcanzarlo, y `porcentaje_tiempo_total`, ese mismo tiempo sumado en todas las rondas entre el tiempo total de búsqueda. En este último pesan más las rondas largas.
- `perfil_anytime.svg`: la calidad media de la mejor solución según el porcentaje de tiempo de búsqueda transcurrido.

Avisa si alguna configuración tiene menos de 20 ejecuciones, el mínimo que exige el enunciado, o si a alguna estrategia le faltan semillas que tienen las demás. Sin `uv`, se puede usar con Docker:

```bash
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/app" -w /app ghcr.io/astral-sh/uv:python3.12-bookworm-slim uv run experimentos/analizar.py resultados/experimentos.csv
```

Las pruebas del script se lanzan con `uv run experimentos/test_analizar.py`.

## Rondas

Los focos aparecen en grupos de 1 a 3, separados entre 1 y 5 instantes. Este calendario se sortea con la semilla y no depende de la estrategia ni del número de unidades.

Las coaliciones se forman por rondas, en las que participan las unidades libres y todos los focos pendientes. Se abre una ronda cuando aparecen focos nuevos, o cuando se libera alguna unidad y quedan focos pendientes. Un foco que no se puede atender sigue pendiente hasta que se asigna en otra ronda o vence su plazo. El número de rondas es, por tanto, un resultado de la ejecución (columna `rondas`).

## Averías

Con `-Pfallos=0.1`, cada vez que una unidad sale hacia un foco tiene una probabilidad del 10 % de averiarse por el camino. La avería es permanente: la unidad se queda donde está y no vuelve a participar.

La coalición se disuelve en ese momento, porque es minimal y sin ese miembro no puede cubrir los requisitos. El foco vuelve a estar pendiente y los demás miembros se detienen donde están y quedan libres, de modo que se abre otra ronda si queda plazo. Cada avería cuenta como una obligación incumplida (`obligaciones_incumplidas`) de la unidad averiada; a sus compañeros no se les atribuye nada.

El sorteo depende solo de la semilla, la unidad y el número de viaje, así que no cambia con el orden en que actúan los agentes.

## Presión temporal

`-Pholgura=0.5` reduce a la mitad el margen de todos los plazos y `-Pholgura=2` lo duplica. El resultado se redondea a instantes enteros, con un mínimo de 1. Con la misma semilla, cambiar la holgura solo cambia los plazos: los focos, sus requisitos y sus instantes de aparición son los mismos, de modo que las ejecuciones se pueden comparar por pares.

## Variantes

La variante no se configura: se deduce de la estrategia.

- **Centralizada**: las unidades libres avisan al agente `centro_coordinacion`, que decide todas las coaliciones con la estrategia elegida y comunica a cada unidad su foco y su rol. Es la variante de todas las estrategias salvo `contract_net`.
- **Descentralizada**: no hay coordinador. Las propias unidades negocian las coaliciones mediante el protocolo Contract Net (`contract_net`).

## Estrategias implementadas

Todas parten de la misma lista de coaliciones minimales factibles de cada foco: las que cubren sus requisitos, llegan antes del plazo y no tienen miembros prescindibles. Solo cambia cómo eligen entre ellas, sin asignar una unidad a más de un foco.

- **`exhaustiva`**: prueba todas las combinaciones posibles y devuelve la de mayor valor total. A igual valor prefiere la que ocupa menos unidades y, después, la que antes llega. Garantiza el óptimo de cada ronda, pero no el del conjunto de la simulación, porque no conoce los focos que aparecerán después. Además, su tiempo crece exponencialmente con el número de unidades y focos.
- **`voraz`**: recorre los focos de mayor a menor valor y asigna a cada uno la coalición disponible con menos miembros y, en caso de empate, la que antes llega. Es rápida, pero no garantiza el óptimo.
- **`aleatoria`**: recorre los focos en orden aleatorio y asigna a cada uno una coalición disponible al azar. Sirve como línea base, y la misma semilla da siempre el mismo resultado; en cada ronda usa una secuencia distinta.
- **`contract_net`**: la unidad libre más cercana a cada foco lo anuncia a las demás, recibe sus propuestas y elige entre ellas con el criterio de `voraz`. Una unidad elegida para varios focos confirma solo el de más valor, y los demás se vuelven a anunciar. No necesita un centro, a cambio de más mensajes.

## Tests

| Comando | Qué ejecuta |
| --- | --- |
| `./gradlew test` | Todos los tests: los de JUnit y, después, los de agentes. |
| `./gradlew test -x testJaCaMo` | Solo los de JUnit (`src/test/java/`). |
| `./gradlew test -x testJaCaMo --tests '*VorazTest'` | Una sola clase de JUnit. |
| `./gradlew testJaCaMo --info` | Solo los de agentes (`src/test/agt/`), con el resultado de cada uno. |
| `./gradlew build` | Compila, ejecuta todos los tests y genera el jar. |

Gradle no repite los tests de JUnit si nada ha cambiado; para forzarlos, añade `--rerun` a `test`. Su informe queda en `build/reports/tests/test/index.html`.

## Javadoc

```bash
./gradlew javadoc
```

La documentación se genera en `build/docs/javadoc/`; para consultarla, abre `index.html` en el navegador. Los avisos sobre `@param` o `@return` ausentes no impiden generarla.
