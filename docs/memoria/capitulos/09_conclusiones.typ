#import "../plantilla.typ": *

= Conclusiones <cap-conclusiones>

== Conclusiones teóricas

*La representación del problema pesa más que el algoritmo elegido.* Con los focos como jugadores, IDP e IP no mejoran a la fuerza bruta. Al adaptar IP para trabajar directamente con $v(C, t)$, obtiene el óptimo de cada ronda en milisegundos, incluso con 25 unidades.

*Las propiedades del dominio ayudan a todos los métodos.* Restringir la búsqueda a coaliciones minimales (Propiedad 1) beneficia también a la exhaustiva, y por eso la ventaja de IDP es mucho menor que la que suponía H1.

*Ser _anytime_ solo es útil si la búsqueda es larga.* IP adaptado termina tan pronto después de encontrar la primera solución que no hay nada que ganar interrumpiéndolo, y H2 no se confirma.

*El valor de Shapley protege a la coalición de sus propios subgrupos, pero no de la competencia externa.* En este dominio, la segunda es la causa principal de inestabilidad, y por eso H3 no se confirma.

De ello se extraen dos ideas. Un reparto justo dentro de la coalición puede ser inestable cuando se considera al resto de agentes. Y justicia y estabilidad no son lo mismo: el valor de Shapley recompensa la aportación, mientras que el núcleo recompensa la escasez.

== Conclusiones prácticas

Para escenarios como los estudiados:

- *Con un centro de coordinación*, IP adaptado es la mejor opción si se quiere garantizar el óptimo de la ronda. La voraz es más sencilla, aún más rápida con 25 unidades y se queda muy cerca del óptimo.
- *Sin un centro*, Contract Net consigue prácticamente el mismo valor que la voraz, a cambio de entre 3 y 5 veces más mensajes.
- *Para repartir el valor*, el criterio igualitario es casi tan estable como el valor de Shapley y mucho más sencillo de calcular. Shapley solo mejora un poco la estabilidad dentro de la coalición.
- *Ante condiciones adversas*, disponer de unidades polivalentes y evitar averías influye más en el resultado que la estrategia elegida.

En cuanto a la plataforma, las dos variantes comparten casi todo el código de los agentes. Además:

- *Entorno (CArtAgO).* El estado compartido está en un solo sitio, lo que ahorra mensajes.
- *Organización (Moise).* Los incumplimientos se detectan sin programarlos en cada agente, pero los plazos se miden en tiempo real y ha hecho falta una norma propia para expresarlos en tiempo de simulación.

== Trabajo futuro

- *Reparto que tenga en cuenta la escasez*, como el que se propone en el Capítulo VIII, y medir cuánta equidad se pierde.
- *Decidir pensando en las rondas siguientes.* Valorar qué unidades conviene dejar libres para los focos que puedan aparecer.
- *Tiempo de cómputo real.* Medir cuándo compensa una respuesta rápida frente a una óptima.
- *Escenarios más grandes y realistas.* Con más unidades y focos simultáneos, un algoritmo _anytime_ podría recuperar su ventaja.
