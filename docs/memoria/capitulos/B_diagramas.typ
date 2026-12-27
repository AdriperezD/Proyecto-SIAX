#import "../plantilla.typ": *

= Diagramas completos <anexo-diagramas>

== Diagramas UML

== Diagramas INGENIAS

== Diagramas AUML

La @fig-auml-contract-net muestra la negociación de un foco `T` en la variante descentralizada. El iniciador y los participantes son unidades libres de la ronda `R`, y $n$ es el número de unidades libres sin contar al iniciador. El iniciador también responde a su propio anuncio y puede elegirse a sí mismo, pero esos mensajes no se envían y no aparecen en el diagrama. Una misma unidad puede ser a la vez iniciadora de un foco y participante en otros.

#figure(
  image("../figuras/auml_contract_net.svg", width: 100%),
  caption: [Diagrama de protocolo AUML del Contract Net adaptado a coaliciones. A la derecha, el número de mensajes de cada tipo.],
) <fig-auml-contract-net>
