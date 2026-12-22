// Comprueba la acción interna rescate.csg.formar.

{ include("tester_agent.asl") }

@[test]
+!test_formar_devuelve_la_asignacion_sin_depender_del_orden
    <- U1 = unidad(u1, [2, 0, 0, 0, 0], 0, 1, 1);
       U2 = unidad(u2, [1, 3, 0, 0, 0], 2, 1, 1);
       F = foco(t1, [1, 2, 0, 0, 0], 1, 1, 3, 6);
       rescate.csg.formar(voraz, [U1, U2], [F], 0, A);
       !assert_equals([asignacion(t1, [[u1, sanitario], [u2, bombero]])], A);
       rescate.csg.formar(voraz, [U2, U1], [F], 0, B);
       !assert_equals(A, B).

@[test]
+!test_formar_falla_si_la_estrategia_no_esta_implementada
    <- rescate.csg.formar(inexistente, [], [], 0, _);
       !assert_true(false).
-!test_formar_falla_si_la_estrategia_no_esta_implementada <- !assert_true(true).
