// Comprueba la acción interna rescate.csg.formar.

{ include("tester_agent.asl") }

@[test]
+!test_formar_devuelve_la_asignacion_sin_depender_del_orden
    <- U1 = unidad(u1, [2, 0, 0, 0, 0], 0, 1, 1);
       U2 = unidad(u2, [1, 3, 0, 0, 0], 2, 1, 1);
       F = foco(t1, [1, 2, 0, 0, 0], 1, 1, 3, 6);
       rescate.csg.formar(voraz, 1, [U1, U2], [F], 0, A, computo(Enumeracion, Perfil, Busqueda, Bytes));
       !assert_equals([asignacion(t1, [[u1, sanitario], [u2, bombero]])], A);
       rescate.csg.formar(voraz, 1, [U2, U1], [F], 0, B, _);
       !assert_equals(A, B);
       !assert_true(Enumeracion > 0 & Busqueda > 0 & Bytes > 0);
       // La voraz solo tiene la solución final.
       !assert_equals([solucion(Busqueda, 6, 6)], Perfil).

// Dos focos compiten por dos unidades intercambiables: hay varias asignaciones posibles por semilla.
@[test]
+!test_formar_aleatoria_solo_depende_de_la_semilla
    <- U1 = unidad(u1, [1, 0, 0, 0, 0], 0, 0, 1);
       U2 = unidad(u2, [1, 0, 0, 0, 0], 0, 0, 1);
       F1 = foco(t1, [1, 0, 0, 0, 0], 0, 0, 10, 1);
       F2 = foco(t2, [1, 0, 0, 0, 0], 0, 0, 10, 1);
       for (.range(S, 1, 20)) {
           rescate.csg.formar(aleatoria, S, [U1, U2], [F1, F2], 0, A, _);
           rescate.csg.formar(aleatoria, S, [U2, U1], [F2, F1], 0, B, _);
           !assert_equals(A, B);
           +asignaciones(A);
       };
       .count(asignaciones(_), N);
       !assert_true(N > 1).

// Atender t1, el foco de más valor, ocuparía a las dos unidades e impediría atender t2 y t3.
@[test]
+!test_formar_con_estrategias_exactas_devuelve_el_optimo
    <- U1 = unidad(u1, [1, 0, 0, 0, 0], 0, 0, 1);
       U2 = unidad(u2, [0, 1, 0, 0, 0], 0, 0, 1);
       F1 = foco(t1, [1, 1, 0, 0, 0], 0, 0, 10, 5);
       F2 = foco(t2, [1, 0, 0, 0, 0], 0, 0, 10, 4);
       F3 = foco(t3, [0, 1, 0, 0, 0], 0, 0, 10, 4);
       for (.member(E, [exhaustiva, idp, ip_anytime, idp_adaptado, ip_anytime_adaptado])) {
           rescate.csg.formar(E, 1, [U1, U2], [F1, F2, F3], 0, A, _);
           !assert_equals([asignacion(t2, [[u1, sanitario]]), asignacion(t3, [[u2, bombero]])], A);
       }.

// Al resolver cada foco por separado, t1 ocupa a las dos unidades, como en la voraz.
@[test]
+!test_formar_foco_a_foco_coincide_con_la_voraz
    <- U1 = unidad(u1, [1, 0, 0, 0, 0], 0, 0, 1);
       U2 = unidad(u2, [0, 1, 0, 0, 0], 0, 0, 1);
       F1 = foco(t1, [1, 1, 0, 0, 0], 0, 0, 10, 5);
       F2 = foco(t2, [1, 0, 0, 0, 0], 0, 0, 10, 4);
       for (.member(E, [voraz, idp_foco_a_foco, ip_anytime_foco_a_foco])) {
           rescate.csg.formar(E, 1, [U1, U2], [F1, F2], 0, A, _);
           !assert_equals([asignacion(t1, [[u1, sanitario], [u2, bombero]])], A);
       }.

@[test]
+!test_formar_falla_si_la_estrategia_no_esta_implementada
    <- rescate.csg.formar(inexistente, 1, [], [], 0, _, _);
       !assert_true(false).
-!test_formar_falla_si_la_estrategia_no_esta_implementada <- !assert_true(true).
