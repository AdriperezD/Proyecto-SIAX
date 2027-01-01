#import "../plantilla.typ": *

= Fundamentación técnica <cap-fundamentacion>

== Encuadre en el área de _MAS Foundations_

Dentro del área de _Multiagent Systems Foundations_, la temática principal de este trabajo es la *formación de coaliciones en juegos cooperativos*. Es el bloque del área que estudia cómo agentes autónomos con capacidades distintas se agrupan para lograr lo que ninguno consigue por separado, y es exactamente la primera de las tres decisiones del problema. Como las coaliciones deben además desplazarse y cumplir plazos, la variante concreta que corresponde al problema es la formación de coaliciones con restricciones espaciales y temporales (CFSTP).

Las otras dos decisiones del problema enlazan con temáticas auxiliares del área:

- *Conceptos de solución de juegos cooperativos* (núcleo y valor de Shapley), para la tercera decisión: repartir el valor y valorar la estabilidad.
- *Asignación de tareas y negociación*, para la variante descentralizada, en la que las unidades acuerdan las coaliciones mediante el protocolo Contract Net @smith1980 en lugar de recibirlas de un coordinador.
- *Comunicación y organización de agentes*, que proporcionan los mecanismos con los que se ejecutan las decisiones: mensajes entre agentes, entorno compartido y grupos con roles y obligaciones.

== Conceptos fundamentales

Cada concepto se introduce a partir de la pregunta del problema a la que responde y se ilustra con el ejemplo de la @sec-descripcion.

=== Juego cooperativo con función característica

Formalmente, un *juego cooperativo con función característica* es un par $Gamma = (A, v)$, donde $A$ es el conjunto de jugadores y $v : 2^A -> RR$ asigna a cada coalición $C subset.eq A$ el valor que sus miembros pueden garantizarse actuando juntos @chalkiadakis2011. En este trabajo los jugadores son las unidades de rescate y el valor de una coalición es el valor del mejor foco que puede resolver a tiempo (@sec-funcion-valor). En el ejemplo, $v({u_1, u_2}) = 6$, porque esas dos unidades pueden resolver el incendio, y $v({u_1}) = 0$, porque un sanitario solo no resuelve ningún foco.

=== Estructuras de coaliciones y el problema CSG

Una *estructura de coaliciones* es una forma de dividir a todos los agentes en grupos: un conjunto $CS = {C_1, ..., C_k}$ de coaliciones no vacías, disjuntas dos a dos y cuya unión es $A$. El problema de *generación de estructuras de coaliciones* (CSG) consiste en encontrar la estructura que maximiza $sum_j v(C_j)$ @rahwan2015. El número de estructuras posibles para $n$ agentes es el número de Bell, que se obtiene con la recurrencia

$ B_(n+1) = sum_(k=0)^n binom(n, k) B_k, quad B_0 = 1, $ <eq-bell>

y crece más deprisa que cualquier exponencial ($B_8 = 4140$, $B_20 approx "5,2" dot 10^13$). Este crecimiento es lo que obliga a comparar algoritmos exactos que exploran el espacio de forma inteligente con algoritmos aproximados.

*Coaliciones solapadas.* Existen modelos en los que un agente puede estar en varias coaliciones a la vez y repartir entre ellas su esfuerzo o sus recursos @chalkiadakis2011. Aquí no se usan, porque una unidad no puede estar en dos focos al mismo tiempo: en cada momento pertenece como mucho a una coalición, aunque puede atender focos distintos en momentos distintos. Permitirlas complicaría el modelo. La solución dejaría de ser una partición, habría que decidir cuánto aporta cada agente a cada coalición y el espacio de búsqueda sería mayor. También sería más difícil definir la estabilidad, porque un agente podría desviarse solo en parte: abandonar una coalición y seguir en las demás.

=== Superaditividad y por qué no se cumple en este problema

Un juego es *superaditivo* si unir dos coaliciones disjuntas nunca empeora el resultado: $v(C union D) >= v(C) + v(D)$ para todo $C inter D = emptyset$. En un juego superaditivo la gran coalición $A$ es siempre una estructura óptima y el problema CSG desaparece. Este problema no es superaditivo por dos motivos propios del dominio:

- *Una coalición atiende un único foco.* En el ejemplo, $v({u_1, u_2}) + v({u_3, u_4, u_5}) = 6 + 8 = 14$, mientras que la unión de ambas solo puede atender un foco, así que valdría como mucho $max(6, 8) = 8$ aunque llegase a tiempo a los dos. En realidad vale 0, por el motivo siguiente: $u_3$ tarda 14 minutos en llegar al incendio y $u_1$ tarda 17 en llegar al derrumbe, más que los plazos respectivos.
- *La coalición llega con su miembro más lento.* Añadir $u_3$, que está en $(9, 7)$, a ${u_1, u_2}$ no aporta nada al incendio y retrasa la llegada del grupo a 14 minutos, más allá del plazo. Por tanto, $v({u_1, u_2, u_3}) = 0 < v({u_1, u_2}) + v({u_3})$.

Esto tiene consecuencias directas sobre los algoritmos aplicables. No se puede tomar la gran coalición como solución ni descartar estructuras con muchas coaliciones pequeñas. Además, los algoritmos que suponen superaditividad para podar el espacio de búsqueda dejan de ser correctos. La falta de superaditividad no afecta, en cambio, a los métodos que exploran el espacio completo de particiones (enumeración, IDP e IP), porque no la suponen. El obstáculo de IDP e IP es otro: suponen que cada coalición tiene un único valor, y aquí no es así.

=== Asignación de tareas: de CSG a SCSGA

En el CSG clásico el valor de una coalición es fijo, pero aquí depende del foco al que se envíe: ${u_1, u_2}$ vale 6 en el incendio y 0 en el derrumbe. Cuando hay que decidir a la vez la partición y la tarea de cada coalición, el problema se denomina *generación simultánea de estructuras de coaliciones y asignación* (SCSGA) @prantare2020. Su elemento básico es un valor para cada par coalición–tarea, $v(C, t)$, en lugar de un valor por coalición. Si a eso se añade que las tareas están en un lugar, tienen un plazo y aparecen con el tiempo, se obtiene el marco CFSTP @ramchurn2010, que es en el que se sitúa este trabajo.

IDP e IP resuelven el CSG clásico, así que no se pueden aplicar directamente. Tampoco basta con dar a cada coalición el valor de su mejor foco, $v(C) = max_t v(C, t)$: si dos coaliciones disjuntas pueden resolver el incendio, el algoritmo sumaría 6 dos veces, aunque el incendio solo se resuelve una. Hay tres formas de salvar esta diferencia:

- *Focos como jugadores.* Se añaden los focos al conjunto de jugadores y solo se da valor a la unión de un foco $t$ con una coalición que pueda resolverlo, $v(C union {t}) = w_t$. Cada foco está en una única coalición de la estructura, de modo que no se puede contar dos veces. El algoritmo no cambia y encuentra el óptimo de la ronda, pero a los jugadores del juego, que eran solo las unidades, se suman los focos.
- *Foco a foco.* Se resuelve un juego por foco, en el que el valor de cada coalición sí es único, y se descuentan las unidades ya asignadas. El algoritmo tampoco cambia, pero solo es óptimo dentro de cada foco.
- *Algoritmo adaptado.* Se modifica el algoritmo para que trabaje directamente con $v(C, t)$, y encuentra el óptimo de la ronda sin añadir jugadores. Para IP se sigue la idea de Präntare y Heintz @prantare2020. Para IDP se plantea una programación dinámica propia, que añade los focos uno a uno.

=== Imputaciones, núcleo y estabilidad

Una vez resuelto un foco, su valor se reparte entre los miembros de la coalición. Un reparto o *imputación* es un vector $x$ que asigna a cada agente una cantidad $x_i >= 0$, de modo que lo repartido en cada coalición coincide con lo que esta obtiene. Un reparto es *estable* si ningún grupo de agentes puede conseguir más por su cuenta que lo que recibe en conjunto. El conjunto de repartos estables es el *núcleo* (_core_):

$ x in Core quad <==> quad sum_(i in S) x_i >= v(S) quad forall S subset.eq A. $ <eq-core>

Si un subgrupo $S$ incumple la desigualdad, sus miembros tienen *incentivo para desviarse*: abandonando sus coaliciones y formando $S$ ganarían más. El núcleo puede estar vacío y, cuando un reparto pertenece a él, la estructura de coaliciones asociada es necesariamente óptima @chalkiadakis2011, lo que relaciona la estabilidad con la calidad del CSG.

=== Valor de Shapley

El *valor de Shapley* @shapley1953 responde a cuánto aporta cada agente: es la media de su contribución marginal cuando los miembros se incorporan a la coalición en todos los órdenes posibles,

$ phi_i (v) = sum_(S subset.eq N without {i}) (|S|! thin (n - |S| - 1)!)/(n!) thin (v(S union {i}) - v(S)). $ <eq-shapley>

Es el único reparto que cumple a la vez eficiencia (reparte todo el valor), simetría (agentes que aportan lo mismo reciben lo mismo), jugador nulo (quien no aporta no recibe) y aditividad. No siempre está en el núcleo. La condición más conocida que lo garantiza es que el juego sea _convexo_, es decir, si la contribución marginal de un agente nunca disminuye al crecer la coalición a la que se une @chalkiadakis2011. Un juego convexo es también superaditivo, así que este no lo es y la garantía no se aplica. Aun así, el valor de Shapley premia a los miembros cuyos subgrupos tienen buenas alternativas, por lo que cabe esperar que reduzca el incentivo para desviarse. Eso es lo que contrasta la hipótesis H3. Su cálculo exacto requiere considerar $n!$ órdenes, por lo que en general se aproxima promediando las contribuciones marginales de varios órdenes elegidos al azar @rozemberczki2022.

=== Nucléolo

El *nucléolo* parte del descontento de cada coalición $S$ con un reparto $x$, que es lo que le falta para igualar lo que conseguiría por su cuenta, $v(S) - sum_(i in S) x_i$. Es la imputación que minimiza el mayor descontento; entre las que empatan, minimiza el segundo mayor, y así sucesivamente. Es único y pertenece al núcleo siempre que este no está vacío @chalkiadakis2011. No se incluye en la comparación porque el enunciado pide los criterios igualitario, proporcional y de Shapley, pero se propone como mejora en el Capítulo VIII.

== Modelo formal del problema <sec-modelo>

Con estos conceptos, el problema de la @sec-descripcion se formaliza como sigue. El modelo es la especificación común que implementan todas las estrategias comparadas.

=== Unidades de rescate

El conjunto de unidades es $A = {a_1, ..., a_n}$, con $n = |A|$. Se consideran $K = 5$ especialidades, $E = {S, B, K, X, D}$ (sanitaria, extinción, canina, excarcelación y aérea). Cada unidad $i in A$ se describe mediante

$ cap_i in {0, ..., 5}^K, quad pos_i in ZZ^2, quad vel_i in RR^+, $ <eq-unidad>

donde $cap_i$ es su vector de capacidades, $pos_i$ su posición en la cuadrícula y $vel_i$ las casillas que recorre por unidad de tiempo.

*Roles.* Los roles que puede desempeñar la unidad $i$ son las especialidades en las que tiene capacidad,

$ Rol(i) = {e in E : cap_(i,e) > 0}. $ <eq-roles>

Cuando la unidad $i$ desempeña el rol $e in Rol(i)$, su aportación es el vector de capacidades enmascarado por ese rol, que conserva solo la componente $e$:

$ cap_i^e = cap_(i,e) dot bold(1)_e, $ <eq-mascara>

donde $bold(1)_e$ es el vector con un 1 en la componente $e$ y 0 en el resto. Por ejemplo, una unidad con $cap_i = (1, 2, 0, 0, 0)$ aporta $(1, 0, 0, 0, 0)$ como sanitario y $(0, 2, 0, 0, 0)$ como bombero. Un *agente con rol* es un par $(i, e)$ con $e in Rol(i)$, y el conjunto de todos ellos se denota $Rol(A) = {(i, e) : i in A, e in Rol(i)}$.

=== Focos de emergencia

Los focos forman el conjunto $T = {t_1, ..., t_m}$. Cada foco $t$ tiene

$ req_t in RR_(>=0)^K, quad loc_t in ZZ^2, quad dl_t in RR^+, quad w_t in RR^+, $ <eq-foco>

Esto es, los requisitos mínimos en cada especialidad, la ubicación, el instante límite (en tiempo absoluto de simulación) y el valor asignado por el centro de mando.

=== Rondas y factibilidad

La ronda $r$ se abre en un instante $tau^r$, y en ella intervienen las unidades libres $A^r subset.eq A$ y los focos pendientes $T^r subset.eq T$ (sin coalición asignada y con $dl_t > tau^r$). Una *coalición* es un conjunto no vacío de agentes con rol disponibles en el que cada unidad aparece una sola vez, es decir, con un único rol:

$ C subset.eq Rol(A^r), quad C != emptyset, quad (i, e), (i, e') in C ==> e = e'. $ <eq-coalicion>

Con un ligero abuso de notación, se escribe $i in C$ si la unidad $i$ forma parte de $C$ con algún rol, y $rho_C (i)$ para ese rol. Una coalición $C$ puede atender un foco $t in T^r$ si se cumplen dos condiciones.

*(1) Cobertura.* La suma de las aportaciones enmascaradas (@eq-mascara) cubre los requisitos componente a componente:

$ sum_((i, e') in C) cap_i^(e') >= req_t quad <==> quad sum_(i in C : rho_C (i) = e) cap_(i,e) >= req_(t,e) quad forall e in E. $ <eq-cobertura>

*(2) Llegada en plazo.* El foco no puede empezar a atenderse hasta que estén presentes todas las capacidades, así que la coalición llega cuando llega su último miembro. Siendo $d$ la distancia de Manhattan,

$ lleg^r (C, t) = tau^r + max_(i in C) (d(pos_i, loc_t))/vel_i <= dl_t. $ <eq-llegada>

Si se cumplen ambas, se dice que $C$ es *factible* para $t$ en la ronda $r$, y se escribe $F^r (C, t)$.

Un foco que queda sin coalición en una ronda sigue pendiente y vuelve a considerarse en las siguientes hasta que se asigna o vence su plazo. No hace falta reconsiderarlo en cada instante: mientras no se libere ninguna unidad, las libres siguen en la misma posición y solo disminuye el plazo restante, por lo que una coalición que no era factible sigue sin serlo.

=== Función de valor <sec-funcion-valor>

Como el valor de una coalición depende del foco al que se envía, el elemento básico del modelo es el valor de asignar $C$ a $t$:

$ v^r (C, t) = cases(w_t & "si" F^r (C, t), 0 & "en otro caso.") $ <eq-valor>

A partir de él se define la función característica del juego sobre conjuntos de unidades $S subset.eq A^r$ como lo que esas unidades podrían obtener eligiendo el mejor reparto de roles y el mejor foco:

$ v^r (S) = max_(C in cal(C)(S)) max_(t in T^r) v^r (C, t), $ <eq-caracteristica>

donde $cal(C)(S)$ son las coaliciones que se obtienen asignando a cada unidad de $S$ uno de sus roles.

Esta segunda definición no se usa para construir la solución, que requiere fijar qué foco atiende cada coalición, sino para analizar la estabilidad. $v^r (S)$ es precisamente lo que el grupo $S$ podría garantizarse si se separara del resto, es decir, su alternativa fuera de la solución propuesta, que es lo que compara el núcleo.

=== Solución de una ronda

Una solución de la ronda $r$ es un par $(CS^r, sigma^r)$ formado por:

- una estructura de coaliciones $CS^r$ sobre $A^r$, en la que cada unidad libre pertenece exactamente a una coalición con un único rol, y
- una asignación $sigma^r : CS^r -> T^r union {emptyset}$ que envía cada coalición a un foco o la deja sin tarea, sin que dos coaliciones atiendan el mismo foco:
  $ sigma^r (C_i) = sigma^r (C_j) ==> sigma^r (C_i) = emptyset quad forall i != j. $ <eq-asignacion>

El valor de la solución y el objetivo de cada ronda son

$ V^r (CS^r, sigma^r) = sum_(C in CS^r) v^r (C, sigma^r (C)), quad (CS^r, sigma^r)^* = op("arg max", limits: #true)_(CS^r, sigma^r) V^r (CS^r, sigma^r). $ <eq-objetivo>

Las unidades de las coaliciones con foco asignado quedan ocupadas hasta resolverlo y después vuelven a estar libres en $loc_t$, de modo que una misma unidad puede atender varios focos a lo largo de la simulación.

El óptimo se define para cada ronda, sin conocer los focos que aparecerán después. Por eso encadenar soluciones óptimas de cada ronda no garantiza el máximo valor total de la simulación, y una estrategia no óptima puede superar en una ejecución concreta a una óptima.

=== Coaliciones minimales

Diremos que $C$ es *minimal* para $t$ si es factible para $t$ y ningún subconjunto suyo (con los mismos roles) lo es. En una coalición minimal todos los roles desempeñados corresponden a requisitos del foco, porque un miembro cuyo rol no es requerido podría retirarse. Esta noción reduce mucho el espacio de búsqueda, que con la elección de roles es todavía mayor que el número de Bell, gracias a la siguiente propiedad.

*Propiedad 1.* Siempre existe una solución óptima en la que cada coalición con foco asignado es minimal para su foco y el resto de unidades forman coaliciones unitarias sin foco.

#justificacion[Sea $C$ una coalición de una solución óptima asignada a $t$, y sea $C' subset.eq C$ minimal para $t$ (existe, porque $C$ es factible). Al retirar los miembros de $C without C'$, manteniendo los roles del resto, el valor no cambia, porque $v^r (C', t) = w_t = v^r (C, t)$. Las unidades retiradas pasan a coaliciones unitarias sin foco, que no restan valor. Repitiendo el argumento con cada coalición se obtiene una solución del mismo valor con la forma indicada.]

En consecuencia, los algoritmos solo necesitan considerar, para cada foco, sus coaliciones minimales factibles. En el ejemplo, ${(u_1, S), (u_2, B)}$ es minimal para el incendio; ${(u_2, B)}$ sola no es factible, por la máscara del rol, y ${u_1, u_2, u_3}$ tampoco lo es, porque $u_3$ llega tarde.

=== Reparto del valor

El valor $w_t$ de un foco resuelto se reparte entre los miembros de la coalición $C$ que lo resolvió mediante un vector $x$ con $sum_(i in C) x_i = w_t$. Se comparan tres criterios, que representan tres ideas distintas de lo que es justo. En todos ellos la aportación de una unidad es la de su rol en la coalición, no su vector completo.

- *Igualitario*: todos los miembros reciben lo mismo, $x_i = w_t \/ |C|$. Es el criterio más sencillo y sirve de referencia, pero ignora tanto lo que aporta cada unidad como sus alternativas.
- *Proporcional a la contribución*: cada unidad recibe en proporción a la parte del requisito de su rol $e = rho_C (i)$ que cubre,
  $ a_i = (min(cap_(i,e), req_(t,e)))/req_(t,e), quad x_i = w_t a_i/(sum_(j in C) a_j). $ <eq-proporcional>
  Premia la aportación directa al foco, pero sigue sin tener en cuenta las alternativas de cada unidad.
- *Valor de Shapley*: se aplica la @eq-shapley al juego interno de la coalición, en el que cada subgrupo $S subset C$ vale lo que podría conseguir por su cuenta, $v^r (S)$ según la @eq-caracteristica (pudiendo sus miembros cambiar de rol), y la coalición completa vale $w_t$. Así, una unidad recibe más cuanto más imprescindible es y cuanto mejores alternativas tiene su subgrupo.

Los dos primeros criterios nunca dan pagos negativos, pero el valor de Shapley sí puede darlos. Ocurre cuando un subgrupo tiene una alternativa que vale más que $w_t$: la unidad que se le une para completar la coalición reduce el valor del grupo, y su contribución marginal es negativa. En ese caso el reparto no es una imputación y no puede estar en el núcleo. Se mantiene el resultado de la fórmula, sin recortarlo a 0, porque señala precisamente que la coalición formada no conviene a parte de sus miembros.

Es importante definir el juego interno de esta forma. Si los subgrupos solo se valorasen respecto al foco asignado y con los roles de la coalición, ningún subconjunto propio de una coalición minimal tendría valor y el valor de Shapley coincidiría siempre con el reparto igualitario. Por el mismo motivo, ambos repartos coinciden cuando ningún subgrupo propio puede resolver un foco pendiente por su cuenta, ni siquiera cambiando de roles.

*Ejemplo.* Supongamos que, además, hay un foco $t_3$ de búsqueda bajo escombros junto a $u_4$ y $u_5$, que requiere $(0, 0, 1, 1, 0)$ y vale 7. La solución óptima sigue enviando ${u_3, u_4, u_5}$ al derrumbe $t_2$ (valor 8), pero ahora ${u_4, u_5}$ tiene una alternativa de valor 7. El reparto igualitario da $8\/3$ a cada uno, de modo que ${u_4, u_5}$ recibe 5,33 $< 7$ y tiene incentivo para desviarse. El valor de Shapley del juego interno da $x = (1\/3, 23\/6, 23\/6)$, de modo que ${u_4, u_5}$ recibe 7,67 $>= 7$ y el reparto es estable. En cambio, si $t_3$ valiese 9, esa misma coalición tendría un reparto de Shapley con $x_(u_3) = -1\/3$.

=== Medida de la estabilidad <sec-estabilidad>

Comprobar la @eq-core exige en principio recorrer los $2^n$ subconjuntos de agentes, pero en este modelo basta con mucho menos.

*Propiedad 2.* Si los pagos no son negativos y algún grupo $S$ bloquea el reparto $x$, es decir, $sum_(i in S) x_i < v^r (S)$, entonces también lo bloquea alguna coalición minimal factible.

#justificacion[Si $v^r (S) > 0$, existen una asignación de roles $C in cal(C)(S)$ y un foco $t$ con $F^r (C, t)$ y $v^r (S) = w_t$. Sea $C' subset.eq C$ minimal para $t$ y $S'$ sus unidades: se cumple que $v^r (S') = w_t$ y, como los pagos no son negativos, $sum_(i in S') x_i <= sum_(i in S) x_i < w_t$.]

Por tanto, la pertenencia al núcleo se verifica recorriendo únicamente las coaliciones minimales de cada foco, que son las mismas que los algoritmos ya enumeran. Si alguna unidad tiene un pago negativo, no hace falta la propiedad: esa unidad bloquea el reparto por sí sola, porque $v^r ({i}) >= 0 > x_i$. La comprobación se hace una vez por ronda, con los pagos de todas sus coaliciones, porque un grupo bloqueante puede reunir unidades de varias; las unidades sin foco reciben 0. A partir de ella se definen las cuatro primeras métricas de esta lista; la quinta se comprueba en cada coalición por separado:

- *Pertenencia al núcleo*: si ninguna coalición minimal ni ninguna unidad por sí sola bloquea el reparto.
- *Unidades con incentivo para desviarse*: las que pertenecen a alguna coalición minimal bloqueante o tienen un pago negativo. No se cuentan las de cualquier grupo bloqueante, porque a uno minimal se le pueden añadir unidades que no aportan nada.
- *Incentivo máximo de desviación*: el mayor valor de $v^r (S) - sum_(i in S) x_i$ entre los grupos comprobados. Si no hay pagos negativos, coincide con el máximo entre todos los grupos; si los hay, es una cota inferior, porque añadir a un grupo una unidad con pago negativo puede aumentar su incentivo.
- *Existencia de un reparto estable*: si algún reparto del valor obtenido estaría en el núcleo. Distingue los casos en los que falla el criterio de reparto de aquellos en los que ningún criterio podría ser estable. Se calcula con el problema lineal
  $ P^r = min_(x >= 0) sum_(i in A^r) x_i quad "sujeto a" quad sum_(i in C) x_i >= w_t quad forall t in T^r, forall C "minimal factible para" t. $ <eq-pago-minimo>
  Una solución de valor $V^r$ tiene algún reparto en el núcleo si y solo si $P^r = V^r$. No puede ser $P^r < V^r$, porque las coaliciones formadas son disjuntas y cada una exige al menos su $w_t$. Si $P^r = V^r$, cada una recibe exactamente su $w_t$, y si $P^r > V^r$ no hay valor suficiente para satisfacer a todos los grupos.
- *Estabilidad interna*: si el reparto de una coalición $C$ que atiende $t$ está en el núcleo de su juego interno, es decir, si ningún subgrupo propio ganaría más por su cuenta:
  $ sum_(i in S) x_i >= v^r (S) quad forall S subset C, S != emptyset. $ <eq-nucleo-interno>
  Es una condición necesaria para pertenecer al núcleo, pero no suficiente, porque no considera los grupos que incluyen unidades de fuera de $C$ ni que la coalición entera prefiera otro foco. Al compararla con la pertenencia al núcleo se distingue la inestabilidad que nace dentro de la coalición de la que provoca la competencia externa. Como las coaliciones son pequeñas, se comprueban todos sus subgrupos.

La equidad se mide con el *índice de Gini* de los pagos de cada coalición,

$ G(C) = (sum_(i in C) sum_(j in C) |x_i - x_j|)/(2 |C| w_t), $ <eq-gini>

que vale 0 si todos los miembros reciben lo mismo. Se calcula dentro de cada coalición, para no mezclar la desigualdad del criterio con la diferencia de valor entre focos. Con pagos negativos deja de estar acotado por 1, así que los repartos que tienen alguno se excluyen de la media y se cuentan aparte.

Por último, el *error del valor de Shapley aproximado* $x$ frente al exacto $phi$ es la desviación media por miembro, como fracción del valor repartido:

$ epsilon(C) = 1/(|C| w_t) sum_(i in C) |x_i - phi_i|. $ <eq-error-shapley>
