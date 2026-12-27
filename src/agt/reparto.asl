// Reparto del valor de una ronda, por el responsable de sus coaliciones. Necesita percibir el estado de
// las tareas y que la ronda se haya abierto en la calculadora con abrirRonda.

// La coalición asignada al foco T en la ronda R ya no tiene que atenderlo. Si ha fallado, el foco puede seguir
// abierto y resolverse en otra ronda, que será la que reparta su valor.
concluida(R, T) :- coalicion_fallida(R, T, _).
concluida(_, T) :- estado(T, resuelto).
concluida(_, T) :- estado(T, caducado).

todas_concluidas(R, Asignaciones) :- not (.member(asignacion(T, _), Asignaciones) & not concluida(R, T)).

// Espera a que concluyan las coaliciones asignadas en la ronda R, reparte el valor de los resueltos y comprueba el núcleo
// una sola vez, porque depende de los pagos de todas las coaliciones.
+!repartir_ronda(R, Asignaciones)
    <- .wait(todas_concluidas(R, Asignaciones));
       .findall([T, C], .member(asignacion(T, C), Asignaciones) & estado(T, resuelto) & not coalicion_fallida(R, T, _), Resueltos);
       !repartir(R, Resueltos, Pagos);
       !comprobar_nucleo(R, Pagos);
       // El lanzador espera a este evento para exportar.
       registrar(ronda_cerrada).

+!repartir(_, [], []).
+!repartir(R, [[T, C] | Resto], Pagos)
    <- ?reparto(Criterio);
       ?permutaciones(M);
       repartir(R, C, T, Criterio, M, PagosT);
       .print("Reparto ", Criterio, " de ", T, ": ", PagosT);
       comprobarNucleoInterno(R, C, T, PagosT, EnNucleoInterno);
       registrar(estabilidad_interna(EnNucleoInterno));
       !medir_equidad(PagosT);
       !medir_error(R, Criterio, C, T, PagosT);
       !repartir(R, Resto, PagosResto);
       .concat(PagosT, PagosResto, Pagos).

// El índice de Gini no está definido con pagos negativos. El margen descarta los debidos al redondeo.
+!medir_equidad(Pagos) : .member([_, X], Pagos) & X < -0.000000001
    <- registrar(pago_negativo).
+!medir_equidad(Pagos)
    <- calcularGini(Pagos, G);
       registrar(gini(G)).

// Solo el criterio aproximado tiene un valor exacto con el que compararse.
+!medir_error(R, shapley_aproximado, C, T, Pagos)
    <- calcularErrorShapley(R, C, T, Pagos, E);
       registrar(error_shapley(E)).
+!medir_error(_, _, _, _, _).

// Sin focos resueltos no hay nada que repartir ni cuya estabilidad medir.
+!comprobar_nucleo(_, []).
+!comprobar_nucleo(R, Pagos)
    <- comprobarNucleo(R, Pagos, EnNucleo, ExisteEstable, Unidades, Incentivo);
       registrar(estabilidad(EnNucleo, ExisteEstable, Unidades, Incentivo)).
