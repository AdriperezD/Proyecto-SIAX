#import "../plantilla.typ": *

= Discusión <cap-discusion>

== Fortalezas

== Debilidades

== Limitaciones

*Alcance del reparto por Shapley.* El valor de Shapley se aplica al juego interno de cada coalición, por lo que no tiene en cuenta a las unidades que podrían sustituir a sus miembros. La conclusión sobre H3 se refiere a esta definición, no a cualquier forma de aplicar el valor de Shapley al problema.

*Análisis posterior.* La estabilidad interna se definió después de observar que H3 no se cumplía. Explica el resultado, pero no se debe interpretar como una hipótesis confirmada.

*Rondas independientes.* La estabilidad se mide con lo que cada grupo podría conseguir en la ronda en curso. No se considera que una unidad pueda preferir esperar a focos futuros.

== Posibles mejoras

*Un reparto que tenga en cuenta la escasez.* El problema lineal de la @eq-pago-minimo ya obtiene pagos estables cuando existen, así que podría usarse como criterio de reparto. Otra opción es el _nucléolo_, que minimiza de forma sucesiva el mayor descontento de los grupos y pertenece al núcleo siempre que este no está vacío @chalkiadakis2011. Ambos serían más estables, a costa de dar poco o nada a las unidades fáciles de sustituir, como muestra el ejemplo del Capítulo VII. Habría que medir, por tanto, cuánta equidad se pierde.
