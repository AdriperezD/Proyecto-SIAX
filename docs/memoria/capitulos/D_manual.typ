#import "../plantilla.typ": *

= Manual de ejecución <anexo-manual>

Este anexo explica cómo ejecutar el sistema, repetir los experimentos y lanzar las pruebas. Todos los comandos se ejecutan desde la raíz del proyecto.

== Requisitos

Solo hace falta tener instalado Java 21. El proyecto incluye el _wrapper_ de Gradle (`./gradlew`, o `gradlew.bat` en Windows), que descarga en la primera ejecución el propio Gradle, JaCaMo 1.3.1 y el resto de dependencias, por lo que esa vez se necesita conexión a internet.

== Ejecutar una simulación

El primer comando lanza `main.jcm` con los valores por defecto, y el segundo cambia algunos parámetros:

#ejemplo[
```
./gradlew run
./gradlew run -Pestrategia=exhaustiva -Psemilla=7 -Punidades=6 -Pfocos=3
```
]

Los parámetros se indican con `-P<parámetro>=<valor>` y todos son opcionales. La @tab-parametros los describe, con el valor por defecto en negrita.

#figure(
  table(
    columns: (0.85fr, 1.35fr, 1.8fr),
    table.header[Parámetro][Valores][Descripción],
    [`estrategia`], [*`voraz`*, `exhaustiva`, `idp`, `idp_foco_a_foco`, `idp_adaptado`, `ip_anytime`, `ip_anytime_foco_a_foco`, `ip_anytime_adaptado`, `aleatoria`, `contract_net`], [Algoritmo de formación de coaliciones. Las versiones de IDP e IP son las de la @tab-versiones. Con `contract_net` se usa la variante descentralizada y con el resto, la centralizada.],
    [`reparto`], [*`igualitario`*, `proporcional`, `shapley`, `shapley_aproximado`], [Criterio de reparto del valor de cada foco.],
    [`permutaciones`], [Entero desde 1 (*1000*)], [Órdenes que muestrea `shapley_aproximado`. No afecta al resto.],
    [`heterogeneidad`], [*`polivalentes`*, `especializadas`], [Unidades con varios roles posibles o con uno solo.],
    [`semilla`], [Entero de 32 bits (*1*)], [Determina las unidades, los focos, sus instantes de aparición, las averías y las elecciones aleatorias.],
    [`unidades`], [Entero desde 1 (*8*)], [Número de unidades de rescate.],
    [`focos`], [Entero desde 1 (*3*)], [Número total de focos de la simulación.],
    [`fallos`], [Número entre 0 y 1 (*0*)], [Probabilidad de que una unidad se averíe en cada viaje.],
    [`holgura`], [Número mayor que 0 (*1*)], [Factor que multiplica el margen de los plazos. Con menos de 1 hay más presión temporal.],
    [`grabar`], [`true`, *`false`*], [Añade la ejecución a la repetición visual.],
  ),
  caption: [Parámetros de una ejecución.],
) <tab-parametros>

Durante la ejecución, la terminal muestra las rondas, las coaliciones formadas, los desplazamientos, las averías y los repartos. El programa termina solo cuando no queda ningún foco activo ni por aparecer. Si un parámetro no es válido o se produce un error, muestra el motivo y Gradle indica que la ejecución ha fallado.

== Resultados

Cada ejecución guarda sus métricas en un fichero CSV del directorio `resultados/`, cuyo nombre contiene toda la configuración:

#ejemplo[
```
exhaustiva_igualitario_polivalentes_s7_u6_f3_m1000_p0_h1.csv
```
]

Con el mismo nombre se guardan otros dos ficheros con el detalle de la ejecución:

- `resultados/eventos/`: una fila por evento y métrica, con el instante de la simulación, el agente que lo registra y lo que aporta.
- `resultados/perfiles/`: una fila por cada solución que encuentra una búsqueda, con los milisegundos que tarda, su valor y la cota del óptimo en ese momento.

Repetir una configuración sustituye sus ficheros. En el principal, tras las columnas de configuración aparecen las de la @tab-columnas.

#figure(
  table(
    columns: (1.25fr, 2fr),
    table.header[Columna][Significado],
    [`valor_total`], [Suma de los valores $w_t$ de los focos resueltos.],
    [`valor_focos`], [Suma de los valores de todos los focos, resueltos o no. El porcentaje del valor conseguido es `100 * valor_total / valor_focos`.],
    [`focos_resueltos`, `focos_caducados`], [Focos resueltos en plazo y focos cuyo plazo venció.],
    [`mensajes`, `bytes_mensajes`], [Mensajes enviados entre agentes y bytes que suma su contenido.],
    [`ms_enumeracion`, `ms_busqueda`], [Milisegundos dedicados a enumerar las coaliciones minimales y a elegir entre ellas, sin el arranque de Java.],
    [`ms_primera_solucion`], [Parte de `ms_busqueda` hasta tener una primera solución completa.],
    [`bytes_busqueda_maximo`], [Memoria que reserva la búsqueda que más necesita. Es un máximo, no una suma.],
    [`rondas`, `rondas_con_reparto`], [Rondas abiertas y rondas con algún foco resuelto.],
    [`rondas_con_optimo`, `rondas_sin_optimo`], [Rondas con un óptimo conocido y mayor que 0, y rondas en las que calcularlo exige demasiado cómputo.],
    [`suma_ratio_optimo`], [Suma de los ratios respecto al óptimo, uno por ronda con óptimo.],
    [`rondas_en_nucleo`], [Rondas cuyo reparto pertenece al núcleo.],
    [`rondas_con_nucleo_no_vacio`], [Rondas en las que existe algún reparto estable.],
    [`unidades_con_incentivo`], [Unidades con incentivo para desviarse, sumadas en todas las rondas.],
    [`incentivo_maximo`], [Mayor incentivo de desviación de todas las rondas.],
    [`repartos_en_nucleo_interno`], [Repartos estables dentro de su coalición (@eq-nucleo-interno). Hay uno por foco resuelto.],
    [`suma_gini`], [Suma de los índices de Gini, uno por reparto sin pagos negativos.],
    [`repartos_con_pago_negativo`], [Repartos excluidos del índice de Gini.],
    [`suma_error_shapley`], [Suma de los errores del valor de Shapley aproximado, uno por reparto. Vale 0 con los demás criterios.],
    [`obligaciones_incumplidas`], [Obligaciones de la organización sin cumplir al caducar el foco o averiarse una unidad. Sin averías vale 0.],
  ),
  caption: [Columnas de métricas del fichero de resultados.],
) <tab-columnas>

Las columnas que empiezan por `suma` acumulan un valor por reparto o por ronda. El ratio medio respecto al óptimo se obtiene dividiendo `suma_ratio_optimo` entre `rondas_con_optimo`; el tamaño medio de los mensajes, dividiendo `bytes_mensajes` entre `mensajes`; el índice de Gini medio se obtiene dividiendo `suma_gini` entre `focos_resueltos - repartos_con_pago_negativo`; y el error medio, dividiendo `suma_error_shapley` entre `focos_resueltos`.

== Repetición visual

Con `-Pgrabar=true`, la ejecución se añade además a `resultados/repeticiones.html`, una página que reproduce paso a paso las ejecuciones grabadas:

#ejemplo[
```
./gradlew run -Pestrategia=ip_anytime_adaptado -Pfocos=5 -Psemilla=30 -Pgrabar=true
```
]

La página se abre en cualquier navegador, sin conexión a internet, y muestra el mapa, las coaliciones, las averías y el estado de los focos en cada instante. Dos selectores permiten elegir el escenario (semilla, unidades, focos, fallos y holgura) y la estrategia. Al cambiar de estrategia se mantiene el instante, para comparar qué hace cada una en el mismo momento. La simulación se puede recorrer con los botones o con el teclado: la barra espaciadora y la flecha derecha avanzan, y la flecha izquierda retrocede.

Repetir una configuración sustituye su grabación, y para empezar de cero basta con borrar el fichero. No se deben lanzar a la vez varias ejecuciones con este parámetro, porque una podría borrar la grabación de otra.

La repetición es solo una ayuda visual que no interviene en los experimentos: el agente `observador` anota lo que publica el entorno, sin enviar mensajes ni tomar decisiones, y la tarea `experimentos` no admite este parámetro. Las ejecuciones grabadas no deben usarse para medir tiempos, porque el observador también consume procesador.

`docs/repeticiones.html` es un ejemplo ya grabado con las diez estrategias en dos escenarios de 8 unidades y 5 focos: sin averías (semilla 30) y con averías (semilla 11 y `fallos` 0,3).

== Repetir los experimentos

La tarea `experimentos` ejecuta todas las combinaciones de los parámetros indicados y reúne sus métricas en `resultados/experimentos.csv`, con una fila por ejecución. Los parámetros son los mismos, pero admiten listas y rangos:

#ejemplo[
```
./gradlew experimentos -Pestrategia=voraz,contract_net -Punidades=8,15 \
    -Pfocos=5,15 -Psemilla=1-10
```
]

Tiene además dos opciones propias:

- `-Pparalelo=<n>`: número de ejecuciones simultáneas (1 por defecto). Con más de una, los tiempos de cómputo no son comparables, porque las ejecuciones compiten por el procesador.
- `-Plimite=<segundos>`: tiempo máximo de cada ejecución, incluido el arranque (120 por defecto).

Si alguna ejecución falla o supera el límite, las demás continúan. La tarea termina con error, indica cuáles han fallado y guarda su salida en `resultados/fallos/`; esas ejecuciones no se incluyen en el CSV. Cada tanda sustituye al `experimentos.csv` anterior, por lo que hay que copiarlo si se quiere conservar.

== Analizar los resultados

El programa `experimentos/analizar.py` aplica los cálculos de la @sec-analisis-estadistico a uno o varios CSV. Necesita la herramienta `uv`, que descarga Python y las librerías con versiones fijas; el README explica cómo usarlo con Docker:

#ejemplo[
```
uv run experimentos/analizar.py resultados/experimentos.csv
uv run experimentos/analizar.py h3.csv --comparar reparto \
    --eje heterogeneidad --salida resultados/analisis_h3
```
]

En el directorio de salida, `resultados/analisis/` por defecto, deja `resumen.csv`, con la media y el intervalo de cada métrica; `comparaciones.csv`, con las pruebas de Wilcoxon, y una figura SVG por métrica. Con `--perfiles <directorio>` analiza también los perfiles _anytime_ y deja `resumen_perfiles.csv`, con las medidas de H2, y la figura `perfil_anytime.svg`. Avisa si alguna configuración tiene menos de 20 ejecuciones o si le faltan semillas.

== Pruebas

#figure(
  table(
    columns: (1.5fr, 1.5fr),
    table.header[Comando][Efecto],
    [`./gradlew build`], [Compila, ejecuta todas las pruebas y genera el fichero jar.],
    [`./gradlew test`], [Ejecuta las pruebas unitarias y las de agentes.],
    [`./gradlew test -x testJaCaMo`], [Ejecuta solo las pruebas unitarias.],
    [`./gradlew testJaCaMo --info`], [Ejecuta solo las pruebas de agentes y muestra el resultado de cada una.],
    [`./gradlew javadoc`], [Genera la documentación del código en `build/docs/javadoc/`.],
  ),
  caption: [Comandos de compilación, prueba y documentación.],
) <tab-comandos>
