// Comprueba las operaciones del artefacto Recolector.

{ include("tester_agent.asl") }

@[test]
+!test_consultar_devuelve_lo_registrado
    <- !crear_recolector(recolector_registrar, R);
       registrar(mensaje(10), 0)[artifact_id(R)];
       registrar(foco_cerrado(resuelto, 6), 0)[artifact_id(R)];
       consultar(bytes_mensajes, Bytes)[artifact_id(R)];
       !assert_equals(10, Bytes);
       consultar(valor_total, Valor)[artifact_id(R)];
       !assert_equals(6, Valor).

@[test]
+!test_consultar_falla_con_una_metrica_desconocida
    <- !crear_recolector(recolector_consultar, R);
       consultar(otra, _)[artifact_id(R)];
       !assert_true(false).
-!test_consultar_falla_con_una_metrica_desconocida[error(action_failed)] <- !assert_true(true).

@[test]
+!test_registrar_falla_con_un_evento_desconocido
    <- !crear_recolector(recolector_desconocido, R);
       registrar(otro(1), 0)[artifact_id(R)];
       !assert_true(false).
-!test_registrar_falla_con_un_evento_desconocido[error(action_failed)] <- !assert_true(true).

// Un directorio no se puede sobrescribir con el CSV.
@[test]
+!test_exportar_falla_si_no_puede_escribir
    <- !crear_recolector(recolector_error, R);
       exportar("build/tmp/recolector_test/ejecucion.csv")[artifact_id(R)];
       !assert_true(true);
       exportar("src")[artifact_id(R)];
       !assert_true(false).
-!test_exportar_falla_si_no_puede_escribir[error(action_failed)] <- !assert_true(true).

// Quien observa el recolector solo recibe eventos cuando se cierra una ronda.
@[test]
+!test_solo_publica_las_rondas_cerradas
    <- !crear_recolector(recolector_cambios, R);
       // Deja pasar el evento de la publicación inicial.
       .wait(200);
       +vigilado(R);
       registrar(mensaje(10), 0)[artifact_id(R)];
       .wait(200);
       !assert_false(republicada(R));
       registrar(ronda_cerrada, 0)[artifact_id(R)];
       .wait(rondas(1)[artifact_id(R)], 2000);
       !assert_true(rondas(1)[artifact_id(R)]).
+rondas(_)[artifact_id(R)] : vigilado(R) <- +republicada(R).

+!crear_recolector(Nombre, R)
    <- makeArtifact(Nombre, "rescate.env.Recolector", [voraz, shapley, 1000, polivalentes, 7, 8, 3, 0, 1], R);
       focus(R).
