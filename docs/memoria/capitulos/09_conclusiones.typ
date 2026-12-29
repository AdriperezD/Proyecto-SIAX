#import "../plantilla.typ": *

= Conclusiones <cap-conclusiones>

== Conclusiones teóricas

*La representación del problema pesa más que el algoritmo elegido.* IDP e IP se diseñaron para un valor por coalición, y aquí el valor depende también del foco. Al convertir los focos en jugadores se conserva el algoritmo, pero no se mejora a la fuerza bruta. Al adaptar IP para trabajar directamente con $v(C, t)$, obtiene el óptimo de cada ronda en milisegundos, incluso con 25 unidades.

*Las propiedades del dominio ayudan a todos los métodos.* Restringir la búsqueda a coaliciones minimales (Propiedad 1) beneficia también a la exhaustiva, y por eso la ventaja de IDP es mucho menor que la que suponía H1.

*Ser _anytime_ solo es útil si la búsqueda es larga.* IP adaptado termina tan pronto después de encontrar la primera solución que no hay nada que ganar interrumpiéndolo, y H2 no se confirma.

*El valor de Shapley protege a la coalición de sus propios subgrupos, pero no de la competencia externa.* En este dominio, la segunda es la causa principal de inestabilidad, y por eso H3 no se confirma.

De ello se extraen dos ideas sobre los conceptos de solución de juegos cooperativos. La primera es que el resultado depende de sobre qué juego se aplican: un reparto justo dentro de la coalición puede ser inestable cuando se considera al resto de agentes. La segunda es que justicia y estabilidad no son lo mismo. El valor de Shapley recompensa la aportación, mientras que el núcleo recompensa la escasez, y con unidades intercambiables ambos criterios se separan.

== Conclusiones prácticas

Los resultados permiten responder al objetivo general, para escenarios como los estudiados:

- *Con un centro de coordinación*, IP adaptado es la mejor opción si se quiere garantizar el óptimo de la ronda. La voraz es una alternativa razonable: es más sencilla, todavía más rápida con 25 unidades y se queda muy cerca del óptimo.
- *Sin un centro*, Contract Net consigue prácticamente el mismo valor que la voraz, a cambio de entre 3 y 5 veces más mensajes.
- *Para repartir el valor*, el criterio igualitario es casi tan estable como el valor de Shapley y mucho más sencillo de calcular. Shapley solo puede compensar si lo que importa es que ningún subgrupo de la propia coalición quede descontento, y aun así la mejora es pequeña.
- *Ante condiciones adversas*, disponer de unidades polivalentes y evitar averías influye más en el resultado que la estrategia elegida.

En cuanto a la plataforma, separar el sistema en las tres dimensiones de JaCaMo ha tenido ventajas concretas:

- *Agentes (Jason).* Las dos variantes comparten casi todo el código de las unidades. Lo único que cambia es qué hace una unidad libre al abrirse una ronda.
- *Entorno (CArtAgO).* Los focos, las coaliciones y las averías son propiedades observables, lo que ahorra mensajes y mantiene el estado compartido en un solo sitio. Una única comprobación de factibilidad sirve a los algoritmos y a la ejecución.
- *Organización (Moise).* Las unidades actúan porque una obligación se lo exige, y los incumplimientos se detectan sin programarlos en cada agente. La principal dificultad ha sido que los plazos de Moise se miden en tiempo real, por lo que ha hecho falta una norma propia para expresarlos en tiempo de simulación.

== Trabajo futuro

- *Reparto que tenga en cuenta la escasez.* Usar como criterio de reparto el problema lineal que comprueba la estabilidad, o el nucléolo, y medir cuánta equidad se pierde.
- *Decidir pensando en las rondas siguientes.* Valorar en cada ronda qué unidades conviene dejar libres para los focos que puedan aparecer, en lugar de optimizar solo la ronda actual.
- *Tiempo de cómputo real.* Hacer que decidir consuma tiempo de simulación, para medir cuándo compensa una respuesta rápida frente a una óptima.
- *Escenarios más grandes y realistas.* Probar con más unidades y focos simultáneos y con datos de emergencias reales, donde un algoritmo _anytime_ podría recuperar su ventaja.
