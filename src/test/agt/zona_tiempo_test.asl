// Comprueba el avance del tiempo, el movimiento y la caducidad de los focos en ZonaCatastrofe.

{ include("tester_agent.asl") }

@[test]
+!test_el_tiempo_avanza_cuando_terminan_todas_las_unidades
    <- makeArtifact(zona_reloj, "rescate.env.ZonaCatastrofe", [1, 2, polivalentes, 0, 1], Z);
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
    <- makeArtifact(zona_viaje, "rescate.env.ZonaCatastrofe", [1, 1, polivalentes, 0, 1], Z);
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
       makeArtifact(zona_focos, "rescate.env.ZonaCatastrofe", [1, 1, polivalentes, 0, 1], Z)[wid(W)];
       focus(Z);
       programarFocos(1)[artifact_id(Z)];
       avanzarTiempo(u1)[artifact_id(Z)];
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
       !assert_false(foco_activo(F)[artifact_id(Z)]);
       !assert_true(cierre(F, Dl)[artifact_id(Z)]).

// Cada aparición de focos abre una ronda sin avanzar el tiempo. Después no hay más, aunque queden focos
// pendientes, porque no se libera ninguna unidad.
@[test]
+!test_abre_una_ronda_en_cada_aparicion_de_focos
    <- createWorkspace(ronda_calendario);
       joinWorkspace(ronda_calendario, W);
       makeArtifact(zona_calendario, "rescate.env.ZonaCatastrofe", [1, 1, polivalentes, 0, 1], Z)[wid(W)];
       focus(Z);
       programarFocos(5)[artifact_id(Z)];
       !assert_true(focos_por_aparecer(5)[artifact_id(Z)]);
       !assert_true(ronda(0, 0)[artifact_id(Z)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(ronda(1, 0)[artifact_id(Z)]);
       !assert_true(instante(0)[artifact_id(Z)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(instante(1)[artifact_id(Z)]);
       !avanzar_hasta_que_aparezcan_todos(Z);
       ?ronda(R, Tau)[artifact_id(Z)];
       !assert_true(instante(Tau)[artifact_id(Z)]);
       for (.range(I, 1, 30)) {
           avanzarTiempo(u1)[artifact_id(Z)];
       };
       !assert_true(ronda(R, Tau)[artifact_id(Z)]).

+!avanzar_hasta_que_aparezcan_todos(Z) : focos_por_aparecer(0)[artifact_id(Z)].
+!avanzar_hasta_que_aparezcan_todos(Z)
    <- avanzarTiempo(u1)[artifact_id(Z)];
       !avanzar_hasta_que_aparezcan_todos(Z).

// t1 sigue pendiente cuando u1 resuelve otro foco.
@[test]
+!test_abre_una_ronda_al_liberarse_unidades_si_quedan_focos_pendientes
    <- createWorkspace(ronda_liberadas);
       joinWorkspace(ronda_liberadas, W);
       makeArtifact(zona_liberadas, "rescate.env.ZonaCatastrofe", [1, 1, polivalentes, 0, 1], Z)[wid(W)];
       focus(Z);
       programarFocos(1)[artifact_id(Z)];
       avanzarTiempo(u1)[artifact_id(Z)];
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(instante(1)[artifact_id(Z)]);
       ?unidad(u1, _, X, Y, _)[artifact_id(Z)];
       // Un foco en la casilla de u1, que lo resuelve al momento y queda libre.
       makeArtifact(foco_inmediato, "rescate.env.Tarea", [foco_inmediato, [1, 0, 0, 0, 0], X, Y, 1000, 1, Z], T)[wid(W)];
       asignar([[u1, sanitario]])[artifact_id(T)];
       atender([[u1, sanitario]])[artifact_id(T)];
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(ronda(2, 1)[artifact_id(Z)]);
       !assert_true(instante(1)[artifact_id(Z)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(ronda(2, 1)[artifact_id(Z)]);
       !assert_true(instante(3)[artifact_id(Z)]).

// Con probabilidad 1 se avería en su primer viaje, sin llegar al destino, y no se vuelve a mover.
@[test]
+!test_una_unidad_averiada_no_llega_ni_se_vuelve_a_mover
    <- makeArtifact(zona_averia, "rescate.env.ZonaCatastrofe", [1, 1, polivalentes, 1, 1], Z);
       focus(Z);
       moverUnidad(u1, 13, 8)[artifact_id(Z)];
       !assert_false(averiada(u1)[artifact_id(Z)]);
       avanzarTiempo(u1)[artifact_id(Z)];
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(averiada(u1)[artifact_id(Z)]);
       ?unidad(u1, _, X, Y, _)[artifact_id(Z)];
       !assert_false(X == 13 & Y == 8);
       avanzarTiempo(u1)[artifact_id(Z)];
       !assert_true(unidad(u1, _, X, Y, _)[artifact_id(Z)]);
       !falla_mover(Z).
+!falla_mover(Z)
    <- moverUnidad(u1, 13, 8)[artifact_id(Z)];
       !assert_true(false).
-!falla_mover(_)[error(action_failed)] <- !assert_true(true).

// Con la semilla 810, u1 se avería 2 instantes después de salir de (12, 15) y u2, a los 6 de salir de (11, 10). Las dos
// tienen velocidad 2 y van a t1, en (4, 16).
@[test]
+!test_una_averia_disuelve_la_coalicion_y_detiene_a_los_demas
    <- createWorkspace(averia_coalicion);
       joinWorkspace(averia_coalicion, W);
       makeArtifact(zona_coalicion, "rescate.env.ZonaCatastrofe", [810, 2, polivalentes, 1, 1], Z)[wid(W)];
       focus(Z);
       programarFocos(1)[artifact_id(Z)];
       !terminar_ambas(Z);
       lookupArtifact(t1, T)[wid(W)];
       focus(T);
       asignar([[u1, sanitario], [u2, sanitario]])[artifact_id(T)];
       moverUnidad(u1, 4, 16)[artifact_id(Z)];
       moverUnidad(u2, 4, 16)[artifact_id(Z)];
       !terminar_ambas(Z);
       !assert_true(estado(t1, asignado)[artifact_id(T)]);
       !terminar_ambas(Z);
       !assert_true(instante(2)[artifact_id(Z)]);
       !assert_true(coalicion_fallida(1, t1, [u1])[artifact_id(Z)]);
       !assert_true(estado(t1, pendiente)[artifact_id(T)]);
       !assert_true(unidad(u1, _, 10, 15, _)[artifact_id(Z)]);
       !assert_true(unidad(u2, _, 9, 10, _)[artifact_id(Z)]);
       // u2 queda libre, así que se abre otra ronda para t1. Como ya no viaja, tampoco se avería.
       !terminar_ambas(Z);
       !assert_true(ronda(2, 2)[artifact_id(Z)]);
       for (.range(I, 1, 6)) {
           !terminar_ambas(Z);
       };
       !assert_true(unidad(u2, _, 9, 10, _)[artifact_id(Z)]);
       !assert_false(averiada(u2)[artifact_id(Z)]).

+!terminar_ambas(Z)
    <- avanzarTiempo(u1)[artifact_id(Z)];
       avanzarTiempo(u2)[artifact_id(Z)].
