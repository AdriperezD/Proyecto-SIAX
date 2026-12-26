// Reparto del valor de una ronda, por el responsable de sus coaliciones. Necesita percibir el estado de
// las tareas y que la ronda se haya abierto en la calculadora con abrirRonda.

cerrado(T) :- estado(T, resuelto).
cerrado(T) :- estado(T, caducado).

// Ninguna de las tareas asignadas sigue abierta.
todas_cerradas(Asignaciones) :- not (.member(asignacion(T, _), Asignaciones) & not cerrado(T)).

// Espera a que se cierren los focos asignados en la ronda R, reparte el valor de los resueltos y comprueba el núcleo
// una sola vez, porque depende de los pagos de todas las coaliciones.
+!repartir_ronda(R, Asignaciones)
    <- .wait(todas_cerradas(Asignaciones));
       .findall([T, C], .member(asignacion(T, C), Asignaciones) & estado(T, resuelto), Resueltos);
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
