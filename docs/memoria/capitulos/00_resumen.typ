#import "../plantilla.typ": *

#heading(numbering: none)[Resumen]

Tras una catástrofe urbana aparecen focos de emergencia que deben atenderse antes de un plazo, y ninguna unidad de rescate puede resolverlos por sí sola. Este trabajo aborda qué grupos de unidades formar, a qué foco enviar cada uno y cómo repartir el valor obtenido, de modo que se resuelva el mayor valor posible y ningún subgrupo tenga motivos para abandonar su grupo.

El problema se modela como un juego cooperativo de _formación de coaliciones_ con restricciones espaciales y temporales (CFSTP), que se resuelve por rondas. Sobre un mismo modelo se comparan seis estrategias: enumeración exhaustiva, programación dinámica (IDP), un algoritmo _anytime_ (IP), una heurística voraz, una negociación descentralizada basada en Contract Net y una asignación aleatoria. También se comparan tres criterios de reparto: igualitario, proporcional y valor de Shapley.

El sistema se implementa en JaCaMo. Las unidades y el centro de coordinación son agentes Jason, el mapa y los focos son artefactos CArtAgO y cada coalición es un grupo Moise con obligaciones sujetas al plazo del foco.

Ninguna de las tres hipótesis se confirma. IDP no mejora a la exhaustiva en varios órdenes de magnitud, e IP no obtiene una buena solución mucho antes de terminar. Sin embargo, una versión de IP adaptada a que el valor de cada coalición dependa del foco alcanza el óptimo de cada ronda en milisegundos, incluso con 25 unidades. La voraz obtiene de media al menos el 97 % de ese óptimo, y Contract Net la iguala sin un centro, a cambio de entre 3 y 5 veces más mensajes. El valor de Shapley es casi tan inestable como el reparto igualitario, porque la inestabilidad procede sobre todo de unidades ajenas a la coalición.

#heading(level: 3, numbering: none)[Palabras clave]

Sistemas multiagente, formación de coaliciones, juegos cooperativos, CFSTP, valor de Shapley, núcleo, algoritmos _anytime_, JaCaMo.
