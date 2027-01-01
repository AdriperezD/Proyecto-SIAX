#import "../plantilla.typ": *

= Discusión <cap-discusion>

== Fortalezas

- *La comparación es justa.* Todas las estrategias parten de las mismas coaliciones minimales y de la misma comprobación de factibilidad, y se enfrentan a los mismos escenarios. Ninguna tiene ventaja por los datos que recibe.
- *Los resultados se pueden repetir.* Todo el azar depende de una semilla y el resultado no depende del orden en que se ejecutan los agentes. Los datos y los comandos están en el repositorio (Anexo C).
- *La calidad se mide respecto al óptimo real de cada ronda.* Lo calcula una búsqueda independiente de las estrategias, que ha terminado en todas las rondas, también con 25 unidades.
- *Los resultados negativos se explican.* Ninguna de las tres hipótesis se confirma, pero en cada caso se identifica la causa: el papel de las coaliciones minimales en H1, el peso de la preparación y los pocos focos por ronda en H2 y la competencia externa en H3.

== Debilidades

- *Los escenarios generados distinguen poco entre estrategias.* La voraz obtiene de media entre el 97 % y el 100 % del óptimo de cada ronda, así que queda poco margen para que un método exacto demuestre su ventaja. Con plazos más holgados aparecen diferencias mayores, pero solo se ha probado con 8 unidades.
- *La referencia exacta no está optimizada.* La exhaustiva no usa cotas, de modo que las mejoras de tiempo respecto a ella son mayores que las que habría frente a una búsqueda con poda.
- *La implementación de IP original se puede mejorar*, como se indica en el Capítulo VII. Sus tiempos son una cota superior de los que tendría una versión más cuidada.
- *IDP adaptado no es IDP.* Conserva la programación dinámica, pero no las divisiones que lo caracterizan, por lo que H1 solo se contrasta en su forma original con la versión que añade los focos como jugadores.
- *Contract Net necesita todas las respuestas.* Una unidad que dejara de responder durante la negociación la bloquearía. En el modelo no ocurre, porque las averías solo se producen en los viajes, pero en un despliegue real habría que añadir un tiempo de espera.

== Limitaciones

*Tamaño y origen de los datos.* Los escenarios son sintéticos, con 25 unidades como máximo y rangos elegidos por nosotros. Las conclusiones no se pueden extender sin más a instancias mayores ni a emergencias reales.

*Ejecuciones que no terminan.* Con 25 unidades, la exhaustiva solo completa 12 de las 20 semillas e IDP adaptado, 15. Como suelen ser las más fáciles, sus tiempos están subestimados y las comparaciones entre ambas tienen menos potencia estadística.

*Óptimo de la ronda y óptimo global.* Ninguna estrategia tiene en cuenta los focos que aparecerán después. Además, dos soluciones empatadas en una ronda pueden llevar a resultados finales distintos, por lo que el valor total de una ejecución depende también de cuál se elija.

*Tiempo de cómputo.* Se mide por separado y no consume tiempo de simulación. Una estrategia lenta no pierde focos por serlo, cosa que sí ocurriría en una emergencia real.

*Alcance del reparto por Shapley.* El valor de Shapley se aplica al juego interno de cada coalición, por lo que no tiene en cuenta a las unidades que podrían sustituir a sus miembros. La conclusión sobre H3 se refiere a esta definición, no a cualquier forma de aplicar el valor de Shapley al problema.

*Rondas independientes.* La estabilidad se mide con lo que cada grupo podría conseguir en la ronda en curso. No se considera que una unidad pueda preferir esperar a focos futuros.

== Posibles mejoras

*Escenarios con más competencia.* Con más focos simultáneos y plazos más holgados debería haber más formas de repartir las unidades y, con ello, más conflictos en los que la voraz se equivoca. Eso permitiría distinguir mejor las estrategias.

*Coaliciones con miembros de reserva.* Con coaliciones minimales, perder a cualquier miembro obliga a disolver el grupo. Añadir una unidad de más en los focos valiosos reduciría el efecto de las averías a cambio de ocupar más unidades.

*Un reparto que tenga en cuenta la escasez.* El problema lineal de la @eq-pago-minimo ya obtiene pagos estables cuando existen, así que podría usarse como criterio de reparto. Otra opción es el _nucléolo_, que minimiza de forma sucesiva el mayor descontento de los grupos y pertenece al núcleo siempre que este no está vacío @chalkiadakis2011. Ambos serían más estables, a costa de dar poco o nada a las unidades fáciles de sustituir, como muestra el ejemplo del Capítulo VII. Habría que medir, por tanto, cuánta equidad se pierde.
