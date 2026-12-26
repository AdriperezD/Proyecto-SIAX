// Comprueba el avance del tiempo, el movimiento y la caducidad de los focos en ZonaCatastrofe.

{ include("tester_agent.asl") }

@[test]
+!test_el_tiempo_avanza_cuando_terminan_todas_las_unidades
    <- makeArtifact(zona_reloj, "rescate.env.ZonaCatastrofe", [1, 2, polivalentes], Z);
       focus(Z);
       // Repetir el aviso de la misma unidad no cuenta dos veces.
       avanzarTiempo(u1)[artifact_id(Z)];
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(instante(0)[artifact_id(Z)]);
       avanzarTiempo(u2)[artifact_id(Z)];
       !assert_true(instante(1)[artifact_id(Z)]).

// Con la semilla 1, u1 está en (14, 6) y su velocidad es 2.
@[test]
+!test_una_unidad_se_mueve_a_su_velocidad_y_se_detiene_en_el_destino
    <- makeArtifact(zona_viaje, "rescate.env.ZonaCatastrofe", [1, 1, polivalentes], Z);
       focus(Z);
       moverUnidad(u1, 13, 8)[artifact_id(Z)];
       !assert_true(unidad(u1, _, 14, 6, _)[artifact_id(Z)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(unidad(u1, _, 13, 7, _)[artifact_id(Z)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(unidad(u1, _, 13, 8, _)[artifact_id(Z)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(unidad(u1, _, 13, 8, _)[artifact_id(Z)]).

@[test]
+!test_un_foco_generado_caduca_al_superar_su_plazo
    <- // En su propio workspace, porque la zona da a las tareas el nombre de su foco.
       createWorkspace(ronda_focos);
       joinWorkspace(ronda_focos, W);
       makeArtifact(zona_focos, "rescate.env.ZonaCatastrofe", [1, 1, polivalentes], Z)[wid(W)];
       focus(Z);
       generarFocos(1)[artifact_id(Z)];
       !assert_true(foco_activo(t1)[artifact_id(Z)]);
       ?foco_activo(F)[artifact_id(Z)];
       lookupArtifact(F, T)[wid(W)];
       focus(T);
       ?foco(F, _, _, _, Dl, _)[artifact_id(T)];
       for (.range(I, 1, Dl)) {
           avanzarTiempo(u1)[artifact_id(Z)];
       };
       // En tau = dl_t todavía está en plazo.
       !assert_true(estado(F, pendiente)[artifact_id(T)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(estado(F, caducado)[artifact_id(T)]);
       !assert_false(foco_activo(F)[artifact_id(Z)]).
