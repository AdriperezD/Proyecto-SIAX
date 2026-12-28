// Comprueba las operaciones del artefacto Recolector.

{ include("tester_agent.asl") }

@[test]
+!test_registrar_actualiza_las_metricas_observables
    <- !crear_recolector(recolector_registrar, R);
       registrar(mensaje(10), 0)[artifact_id(R)];
       registrar(computo(3, [solucion(0.25, 4, 6), solucion(0.375, 6, 6)], 0.5, 640), 0)[artifact_id(R)];
       registrar(foco_cerrado(resuelto, 6), 0)[artifact_id(R)];
       registrar(foco_cerrado(caducado, 4), 0)[artifact_id(R)];
       !assert_true(mensajes(1)[artifact_id(R)]);
       !assert_true(bytes_mensajes(10)[artifact_id(R)]);
       !assert_true(ms_enumeracion(3)[artifact_id(R)]);
       !assert_true(ms_primera_solucion(0.25)[artifact_id(R)]);
       !assert_true(ms_busqueda(0.5)[artifact_id(R)]);
       !assert_true(bytes_busqueda_maximo(640)[artifact_id(R)]);
       !assert_true(valor_total(6)[artifact_id(R)]);
       !assert_true(focos_resueltos(1)[artifact_id(R)]);
       !assert_true(focos_caducados(1)[artifact_id(R)]).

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

// Quien observa el recolector solo recibe eventos de las métricas que cambian.
@[test]
+!test_solo_publica_las_metricas_que_cambian
    <- !crear_recolector(recolector_cambios, R);
       // Deja pasar los eventos de la publicación inicial.
       .wait(200);
       +vigilado(R);
       registrar(mensaje(10), 0)[artifact_id(R)];
       .wait(mensajes(1)[artifact_id(R)], 2000);
       .wait(200);
       !assert_false(republicada(R)).
+suma_gini(_)[artifact_id(R)] : vigilado(R) <- +republicada(R).

+!crear_recolector(Nombre, R)
    <- makeArtifact(Nombre, "rescate.env.Recolector", [voraz, shapley, 1000, polivalentes, 7, 8, 3, 0, 1], R);
       focus(R).
