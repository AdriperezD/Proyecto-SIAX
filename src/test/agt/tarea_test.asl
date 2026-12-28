// Comprueba las operaciones del artefacto Tarea enlazado con ZonaCatastrofe. Los focos
// se sitúan en la casilla de u1. Con la semilla 1, u1, u2 y u3 pueden ser sanitario y bombero, y u2 no
// está en la casilla de u1.

{ include("tester_agent.asl") }

@[test]
+!test_asignar_y_atender_resuelve_el_foco
    <- !crear_tarea(t1, [1, 0, 0, 0, 0], T);
       ?foco(t1, Req, _, _, Dl, W);
       !assert_equals([1, 0, 0, 0, 0], Req);
       !assert_equals(1000, Dl);
       !assert_equals(6.5, W);
       !assert_true(estado(t1, pendiente));
       asignar([[u1, sanitario]])[artifact_id(T)];
       !assert_true(estado(t1, asignado));
       !assert_true(coalicion_asignada(0, t1, [[u1, sanitario]]));
       atender([[u1, sanitario]])[artifact_id(T)];
       !assert_true(estado(t1, resuelto)).

@[test]
+!test_un_foco_asignado_no_admite_otra_coalicion
    <- !crear_tarea(t2, [1, 0, 0, 0, 0], T);
       asignar([[u1, sanitario]])[artifact_id(T)];
       !falla_asignar([[u2, sanitario]], T);
       !falla_atender([[u2, sanitario]], T);
       !falla_atender([[u1, bombero]], T);
       !assert_true(estado(t2, asignado)).

@[test]
+!test_sin_cobertura_vuelve_a_pendiente_y_se_puede_reasignar
    <- !crear_tarea(t3, [1, 1, 0, 0, 0], T);
       asignar([[u1, sanitario], [u2, bombero]])[artifact_id(T)];
       // u2 no se presenta.
       atender([[u1, sanitario]])[artifact_id(T)];
       !assert_true(estado(t3, pendiente));
       !assert_true(coalicion_fallida(0, t3, []));
       asignar([[u1, sanitario], [u3, bombero]])[artifact_id(T)];
       !assert_true(estado(t3, asignado)).

@[test]
+!test_no_se_atiende_hasta_haber_llegado_al_foco
    <- !crear_tarea(t5, [1, 0, 0, 0, 0], T);
       asignar([[u2, sanitario]])[artifact_id(T)];
       !falla_atender([[u2, sanitario]], T);
       !assert_true(estado(t5, asignado)).

@[test]
+!test_rechaza_coaliciones_no_validas
    <- !crear_tarea(t4, [1, 0, 0, 0, 0], T);
       !falla_atender([[u1, sanitario]], T);
       !falla_asignar([], T);
       !falla_asignar([u1], T);
       !falla_asignar([[u99, sanitario]], T);
       !falla_asignar([[u1, piloto]], T);
       !falla_asignar([[u1, sanitario], [u1, bombero]], T);
       !assert_true(estado(t4, pendiente)).

// Cada test usa su propia zona, porque se ejecutan a la vez en el mismo workspace.
+!crear_tarea(Id, Req, T)
    <- .concat("zona_", Id, NombreZona);
       makeArtifact(NombreZona, "rescate.env.ZonaCatastrofe", [1, 3, polivalentes, 0, 1], Zona);
       focus(Zona);
       ?unidad(u1, _, X, Y, _);
       makeArtifact(Id, "rescate.env.Tarea", [Id, Req, X, Y, 1000, 6.5, Zona], T);
       focus(T).

+!falla_asignar(C, T)
    <- asignar(C)[artifact_id(T)];
       !assert_true(false).
-!falla_asignar(_, _)[error(action_failed)] <- !assert_true(true).

+!falla_atender(C, T)
    <- atender(C)[artifact_id(T)];
       !assert_true(false).
-!falla_atender(_, _)[error(action_failed)] <- !assert_true(true).
