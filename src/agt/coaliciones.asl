// Situación de las coaliciones asignadas, a partir de lo que publica la zona. Un foco puede tener varias, en rondas
// distintas, si las anteriores se han disuelto por la avería de alguna unidad.

// La coalición C, asignada al foco T en la ronda R, todavía tiene que atenderlo.
vigente(R, T, C) :- coalicion_asignada(R, T, C) & not coalicion_fallida(R, T, _) & foco_activo(T).

// La unidad I no puede formar parte de otra coalición.
no_disponible(I) :- averiada(I).
no_disponible(I) :- vigente(_, _, C) & .member([I, _], C).
