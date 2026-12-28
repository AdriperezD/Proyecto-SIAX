// Reparto del valor de una ronda, por el responsable de sus coaliciones. Necesita percibir el estado de
// las tareas y que la ronda se haya abierto en la calculadora con abrirRonda. Las medidas del reparto de un foco se
// registran en el instante en que se cerró; las del núcleo, en el del último, y la propia ronda, en el de su apertura.
// No se usa el actual porque el tiempo sigue avanzando mientras este agente las calcula.

// La coalición asignada al foco T en la ronda R ya no tiene que atenderlo. Si ha fallado, el foco puede seguir
// abierto y resolverse en otra ronda, que será la que reparta su valor.
concluida(R, T) :- coalicion_fallida(R, T, _).
concluida(_, T) :- estado(T, resuelto).
concluida(_, T) :- estado(T, caducado).

todas_concluidas(R, Asignaciones) :- not (.member(asignacion(T, _), Asignaciones) & not concluida(R, T)).

// Espera a que concluyan las coaliciones asignadas en la ronda R, abierta en Tau, reparte el valor de los resueltos y comprueba el núcleo
// una sola vez, porque depende de los pagos de todas las coaliciones.
+!repartir_ronda(R, Tau, Asignaciones)
    <- .wait(todas_concluidas(R, Asignaciones));
       .findall([T, C], .member(asignacion(T, C), Asignaciones) & estado(T, resuelto) & not coalicion_fallida(R, T, _), Resueltos);
       !repartir(R, Resueltos, Pagos);
       .findall(Cierre, .member([T, _], Resueltos) & cierre(T, Cierre), Cierres);
       !comprobar_nucleo(R, Pagos, Cierres);
       // El lanzador espera a este evento para exportar.
       registrar(ronda_cerrada, Tau).

+!repartir(_, [], []).
+!repartir(R, [[T, C] | Resto], Pagos)
    <- // La tarea publica su estado justo antes de que la zona publique el cierre.
       .wait(cierre(T, _));
       ?cierre(T, Tau);
       ?reparto(Criterio);
       ?permutaciones(M);
       repartir(R, C, T, Criterio, M, PagosT);
       .print("Reparto ", Criterio, " de ", T, ": ", PagosT);
       comprobarNucleoInterno(R, C, T, PagosT, EnNucleoInterno);
       registrar(estabilidad_interna(EnNucleoInterno), Tau);
       !medir_equidad(PagosT, Tau);
       !medir_error(R, Criterio, C, T, PagosT, Tau);
       !repartir(R, Resto, PagosResto);
       .concat(PagosT, PagosResto, Pagos).

// El índice de Gini no está definido con pagos negativos. El margen descarta los debidos al redondeo.
+!medir_equidad(Pagos, Tau) : .member([_, X], Pagos) & X < -0.000000001
    <- registrar(pago_negativo, Tau).
+!medir_equidad(Pagos, Tau)
    <- calcularGini(Pagos, G);
       registrar(gini(G), Tau).

// Solo el criterio aproximado tiene un valor exacto con el que compararse.
+!medir_error(R, shapley_aproximado, C, T, Pagos, Tau)
    <- calcularErrorShapley(R, C, T, Pagos, E);
       registrar(error_shapley(E), Tau).
+!medir_error(_, _, _, _, _, _).

// Sin focos resueltos no hay nada que repartir ni cuya estabilidad medir.
+!comprobar_nucleo(_, [], _).
+!comprobar_nucleo(R, Pagos, Cierres)
    <- comprobarNucleo(R, Pagos, EnNucleo, ExisteEstable, Unidades, Incentivo);
       .max(Cierres, Tau);
       registrar(estabilidad(EnNucleo, ExisteEstable, Unidades, Incentivo), Tau).
