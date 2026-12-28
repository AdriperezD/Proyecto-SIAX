#import "../plantilla.typ": *

#heading(numbering: none)[Resumen]

Tras una catástrofe urbana aparecen, en distintos puntos y a lo largo de varias horas, focos de emergencia que deben atenderse antes de un plazo. Para ello se dispone de unidades de rescate de distinto tipo, ninguna de las cuales puede resolver un foco por sí sola. Este trabajo aborda qué grupos de unidades formar, a qué foco enviar cada uno y cómo repartir el valor obtenido, de modo que se resuelva el mayor valor posible dentro de plazo y ningún subgrupo tenga motivos para abandonar su grupo.

El problema se modela como un juego cooperativo de _formación de coaliciones_ con restricciones espaciales y temporales (CFSTP), que se resuelve por rondas. El número de agrupaciones posibles crece según el número de Bell y, como una coalición llega cuando llega su miembro más lento, reunir más unidades no siempre es mejor.

Sobre un mismo modelo se comparan seis estrategias: enumeración exhaustiva, programación dinámica (IDP), un algoritmo _anytime_ (IP), una heurística voraz, una variante descentralizada basada en Contract Net y una asignación aleatoria. También se comparan tres criterios de reparto (igualitario, proporcional y valor de Shapley), cuya estabilidad se mide con la proporción de rondas en las que el reparto pertenece al núcleo, es decir, en las que ningún grupo de unidades ganaría más por su cuenta. El sistema se implementa en JaCaMo: las unidades y el centro de coordinación son agentes Jason, el mapa y los focos son artefactos CArtAgO y cada coalición es un grupo Moise con obligaciones sujetas al plazo del foco.

Los experimentos sobre el reparto muestran que el valor de Shapley pertenece al núcleo casi con la misma frecuencia que el igualitario, porque la inestabilidad procede sobre todo de unidades ajenas a la coalición.

#pendiente[Añadir la conclusión sobre H1 (IDP frente a la exhaustiva) y H2 (calidad del algoritmo _anytime_) cuando haya resultados, sin pasar de 300 palabras en total.]

#heading(level: 3, numbering: none)[Palabras clave]

Sistemas multiagente, formación de coaliciones, juegos cooperativos, CFSTP, valor de Shapley, núcleo, algoritmos _anytime_, JaCaMo.
